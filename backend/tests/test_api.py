import os
import time

os.environ["DATABASE_URL"] = "sqlite:///./test_tb.db"
os.environ["ORDER_STAGE_SECONDS"] = "1"

import pytest
from fastapi.testclient import TestClient

from app.main import app
from app.database import Base, engine


@pytest.fixture(scope="module")
def client():
    Base.metadata.drop_all(engine)
    with TestClient(app) as c:
        yield c
    os.remove("test_tb.db")


def signup(c, email, city="Pune", name="Test"):
    r = c.post("/auth/register", json={"name": name, "email": email, "password": "secret1", "city": city})
    assert r.status_code == 200, r.text
    return {"Authorization": "Bearer " + r.json()["token"]}


def test_full_flow(client):
    c = client
    h = signup(c, "a@x.com")
    assert c.post("/auth/register", json={"name": "A", "email": "a@x.com", "password": "secret1"}).status_code == 409
    assert c.post("/auth/login", json={"email": "a@x.com", "password": "bad"}).status_code == 401
    assert c.post("/auth/login", json={"email": "A@x.com", "password": "secret1"}).status_code == 200
    assert c.get("/me").status_code == 401

    me = c.get("/me", headers=h).json()
    assert me["wallet"] == 200 and me["points"] == 100

    # discovery
    pune = c.get("/restaurants", params={"city": "Pune"}).json()
    assert len(pune) == 4
    assert [r["name"] for r in c.get("/restaurants", params={"city": "Pune", "q": "biryani"}).json()] == []
    assert len(c.get("/restaurants", params={"city": "Bengaluru", "q": "biryani"}).json()) == 1
    assert all(r["dining"] for r in c.get("/restaurants", params={"dining": True}).json())
    rid = pune[0]["id"]
    menu = c.get(f"/restaurants/{rid}").json()["menu"]
    assert menu and "price" in menu[0]
    healthy = c.get("/healthy/dishes", params={"max_calories": 300, "veg": True}).json()
    assert healthy and all(d["calories"] <= 300 and d["veg"] for d in healthy)

    # order with coupon, wallet payment
    items = [{"item_id": menu[0]["id"], "qty": 1}, {"item_id": menu[1]["id"], "qty": 1}]
    body = {"restaurant_id": rid, "items": items, "coupon": "welcome50", "payment_method": "wallet"}
    q = c.post("/orders/quote", json=body, headers=h).json()
    assert q["coupon_off"] == 50 and q["total"] == q["subtotal"] + q["delivery_fee"] - 50
    assert c.post("/orders", json=body, headers=h).status_code == 400  # wallet 200 is too little
    body["payment_method"] = "cod"
    o = c.post("/orders", json=body, headers=h).json()
    assert o["total"] == q["total"] and o["status"] == "placed"
    assert c.post("/orders", json=body, headers=h).status_code == 400  # coupon already used
    assert c.get("/me", headers=h).json()["points"] == 100 + q["total"] // 10

    # cancel while "placed", then rebook
    time.sleep(0.2)
    cancel = c.post(f"/orders/{o['id']}/cancel", headers=h)
    assert cancel.status_code == 200 and cancel.json()["status"] == "cancelled"
    body["coupon"] = None
    o2 = c.post("/orders", json=body, headers=h).json()

    # live tracking over websocket
    with c.websocket_connect(f"/ws/orders/{o2['id']}?token={h['Authorization'].split()[1]}") as ws:
        statuses = []
        while True:
            msg = ws.receive_json()
            statuses.append(msg["status"])
            if msg["status"] == "delivered":
                break
    assert statuses[0] == "placed" and statuses[-1] == "delivered" and "out_for_delivery" in statuses
    assert c.post(f"/orders/{o2['id']}/cancel", headers=h).status_code == 400

    # support: refund to wallet
    before = c.get("/me", headers=h).json()["wallet"]
    t = c.post("/support/tickets", json={"order_id": o2["id"], "issue": "missing_item"}, headers=h).json()
    assert t["status"] == "resolved" and t["refund"] > 0
    assert c.get("/me", headers=h).json()["wallet"] == before + t["refund"]
    assert c.post("/support/tickets", json={"order_id": o2["id"], "issue": "quality"}, headers=h).status_code == 409

    # wallet
    assert c.post("/wallet/topup", json={"amount": 500}, headers=h).json()["wallet"] == before + t["refund"] + 500
    w = c.get("/wallet", headers=h).json()
    assert w["transactions"] and w["coupons"]


def test_gift_flow(client):
    c = client
    sender = signup(c, "s@x.com", "Pune", "Sender")
    friend = signup(c, "f@x.com", "Chennai", "Friend")
    assert c.post("/gifts", json={"recipient_name": "F", "recipient_city": "Chennai", "amount": 500},
                  headers=sender).status_code == 400  # wallet only 200
    c.post("/wallet/topup", json={"amount": 1000}, headers=sender)
    v = c.post("/gifts", json={"recipient_name": "Friend", "recipient_city": "Chennai", "amount": 300,
                               "message": "Enjoy"}, headers=sender).json()
    assert c.get("/me", headers=sender).json()["wallet"] == 900
    assert c.post("/gifts/claim", json={"code": v["code"]}, headers=sender).status_code == 400
    assert c.post("/gifts/claim", json={"code": v["code"].lower()}, headers=friend).status_code == 200
    assert c.post("/gifts/claim", json={"code": v["code"]}, headers=friend).status_code == 400
    mine = c.get("/gifts/mine", headers=friend).json()
    assert mine[0]["from"] == "Sender"

    chennai = c.get("/restaurants", params={"city": "Chennai"}).json()[0]
    menu = c.get(f"/restaurants/{chennai['id']}").json()["menu"]
    pune = c.get("/restaurants", params={"city": "Pune"}).json()[0]
    pmenu = c.get(f"/restaurants/{pune['id']}").json()["menu"]
    wrong = {"restaurant_id": pune["id"], "items": [{"item_id": pmenu[0]["id"], "qty": 1}],
             "voucher_id": v["id"], "payment_method": "cod"}
    assert c.post("/orders", json=wrong, headers=friend).status_code == 400  # wrong city
    ok = {"restaurant_id": chennai["id"], "items": [{"item_id": menu[0]["id"], "qty": 1}],
          "voucher_id": v["id"], "payment_method": "wallet"}
    o = c.post("/orders", json=ok, headers=friend)
    assert o.status_code == 200, o.text
    assert o.json()["total"] == 0
    assert c.get("/gifts/sent", headers=sender).json()[0]["status"] == "used"


def test_reservation_arcade_points(client):
    c = client
    h = signup(c, "r@x.com")
    r = [x for x in c.get("/restaurants", params={"city": "Pune", "dining": True}).json()][0]
    assert c.post("/reservations", json={"restaurant_id": r["id"], "slot": "2020-01-01T20:00", "guests": 2},
                  headers=h).status_code == 400
    res = c.post("/reservations", json={"restaurant_id": r["id"], "slot": "2099-01-01T20:00", "guests": 2}, headers=h)
    assert res.status_code == 200
    assert c.post(f"/reservations/{res.json()['id']}/cancel", headers=h).json()["status"] == "cancelled"
    nodine = [x for x in c.get("/restaurants", params={"city": "Pune"}).json() if not x["dining"]][0]
    assert c.post("/reservations", json={"restaurant_id": nodine["id"], "slot": "2099-01-01T20:00", "guests": 2},
                  headers=h).status_code == 400

    for _ in range(4):
        s = c.post("/arcade/score", json={"game": "tap_rush", "score": 200}, headers=h).json()
    assert s["points"] == 100 + 60 and s["daily_cap_reached"] is True
    assert c.get("/arcade/leaderboard").json()[0]["best"] == 200

    # points redemption
    rest = c.get("/restaurants", params={"city": "Pune"}).json()[1]
    menu = c.get(f"/restaurants/{rest['id']}").json()["menu"]
    body = {"restaurant_id": rest["id"], "items": [{"item_id": menu[0]["id"], "qty": 1}], "use_points": 100,
            "payment_method": "cod"}
    q = c.post("/orders/quote", json=body, headers=h).json()
    assert q["points_off"] == 10
