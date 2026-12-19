import asyncio
from contextlib import asynccontextmanager
import random
import string
from datetime import datetime, timedelta

from fastapi import Depends, FastAPI, HTTPException, Query, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from sqlalchemy import func, or_
from sqlalchemy.orm import Session

from . import logic
from .database import Base, SessionLocal, engine, get_db
from .models import (GameScore, MenuItem, Order, OrderItem, Reservation, Restaurant, Ticket, User, Voucher,
                     WalletTxn, now)
from .security import current_user, hash_password, make_token, user_from_token, verify_password
from .seed import seed_if_empty

CITIES = ["Pune", "Mumbai", "Bengaluru", "Chennai"]

@asynccontextmanager
async def lifespan(_: FastAPI):
    Base.metadata.create_all(engine)
    with SessionLocal() as db:
        seed_if_empty(db)
    yield


app = FastAPI(title="Timely Bite API", version="1.0", lifespan=lifespan)
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])




def iso(dt: datetime) -> str:
    return dt.isoformat(timespec="seconds")


# ---------------------------------------------------------------- serializers
def s_user(u: User):
    return {"id": u.id, "name": u.name, "email": u.email, "city": u.city, "address": u.address,
            "wallet": u.wallet, "points": u.points}


def s_rest(r: Restaurant):
    return {"id": r.id, "name": r.name, "cuisine": r.cuisine, "city": r.city, "area": r.area,
            "rating": r.rating, "eta_min": r.eta_min, "emoji": r.emoji, "image_url": r.image_url,
            "dining": r.dining, "price_for_two": r.price_for_two}


def s_item(i: MenuItem, with_rest=False):
    d = {"id": i.id, "restaurant_id": i.restaurant_id, "name": i.name, "description": i.description,
         "price": i.price, "category": i.category, "veg": i.veg, "calories": i.calories,
         "protein": i.protein, "healthy": i.healthy, "emoji": i.emoji, "image_url": i.image_url}
    if with_rest:
        d["restaurant_name"] = i.restaurant.name
    return d


def s_order(o: Order):
    t = logic.tracking(o)
    return {"id": o.id, "restaurant_id": o.restaurant_id, "restaurant_name": o.restaurant.name,
            "restaurant_emoji": o.restaurant.emoji, "status": t["status"], "label": t["label"],
            "subtotal": o.subtotal, "delivery_fee": o.delivery_fee, "discount": o.discount,
            "total": o.total, "payment_method": o.payment_method, "address": o.address,
            "created_at": iso(o.created_at) + "Z",
            "items": [{"name": l.name, "price": l.price, "qty": l.qty} for l in o.lines]}


def s_txn(t: WalletTxn):
    return {"id": t.id, "amount": t.amount, "points": t.points, "kind": t.kind,
            "description": t.description, "created_at": iso(t.created_at) + "Z"}


def s_res(r: Reservation):
    return {"id": r.id, "restaurant_id": r.restaurant_id, "restaurant_name": r.restaurant.name,
            "slot": iso(r.slot), "guests": r.guests, "status": r.status}


def s_voucher(v: Voucher):
    return {"id": v.id, "code": v.code, "recipient_name": v.recipient_name,
            "recipient_city": v.recipient_city, "amount": v.amount, "message": v.message,
            "status": v.status, "created_at": iso(v.created_at) + "Z"}


def s_ticket(t: Ticket):
    return {"id": t.id, "order_id": t.order_id, "issue": t.issue, "status": t.status,
            "resolution": t.resolution, "refund": t.refund, "created_at": iso(t.created_at) + "Z"}


# ---------------------------------------------------------------- schemas
class RegisterIn(BaseModel):
    name: str = Field(min_length=1, max_length=80)
    email: str = Field(min_length=3, max_length=120)
    password: str = Field(min_length=6, max_length=100)
    city: str = "Pune"


class LoginIn(BaseModel):
    email: str
    password: str


class ProfileIn(BaseModel):
    name: str | None = None
    city: str | None = None
    address: str | None = None


class Line(BaseModel):
    item_id: int
    qty: int


class QuoteIn(BaseModel):
    restaurant_id: int
    items: list[Line]
    coupon: str | None = None
    voucher_id: int | None = None
    use_points: int = 0


class OrderIn(QuoteIn):
    payment_method: str = "wallet"  # wallet | cod
    address: str | None = None


class TopupIn(BaseModel):
    amount: int = Field(ge=10, le=10000)


class ReserveIn(BaseModel):
    restaurant_id: int
    slot: str  # ISO local time, e.g. 2026-12-24T20:30
    guests: int = Field(ge=1, le=12)


class GiftIn(BaseModel):
    recipient_name: str = Field(min_length=1, max_length=80)
    recipient_city: str
    amount: int = Field(ge=100, le=5000)
    message: str = Field(default="", max_length=200)


class ClaimIn(BaseModel):
    code: str


class TicketIn(BaseModel):
    order_id: int
    issue: str
    description: str = ""


class ScoreIn(BaseModel):
    game: str = Field(max_length=30)
    score: int = Field(ge=0, le=100000)


# ---------------------------------------------------------------- auth
@app.get("/health")
def health():
    return {"ok": True}


@app.post("/auth/register")
def register(p: RegisterIn, db: Session = Depends(get_db)):
    email = p.email.strip().lower()
    if "@" not in email:
        raise HTTPException(400, "Enter a valid email")
    if db.query(User).filter(User.email == email).first():
        raise HTTPException(409, "This email is already registered")
    city = p.city if p.city in CITIES else "Pune"
    user = User(name=p.name.strip(), email=email, password_hash=hash_password(p.password), city=city)
    db.add(user)
    db.flush()
    logic.add_txn(db, user, amount=200, points=100, kind="bonus", description="Welcome bonus")
    db.commit()
    return {"token": make_token(user.id), "user": s_user(user)}


@app.post("/auth/login")
def login(p: LoginIn, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.email == p.email.strip().lower()).first()
    if user is None or not verify_password(p.password, user.password_hash):
        raise HTTPException(401, "Wrong email or password")
    return {"token": make_token(user.id), "user": s_user(user)}


@app.get("/me")
def me(user: User = Depends(current_user)):
    return s_user(user)


@app.put("/me")
def update_me(p: ProfileIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    if p.name and p.name.strip():
        user.name = p.name.strip()
    if p.city:
        if p.city not in CITIES:
            raise HTTPException(400, "City not supported yet")
        user.city = p.city
    if p.address is not None:
        user.address = p.address.strip()[:200]
    db.commit()
    return s_user(user)


@app.get("/cities")
def cities():
    return CITIES


# ---------------------------------------------------------------- discovery
@app.get("/restaurants")
def restaurants(city: str | None = None, q: str | None = None, cuisine: str | None = None,
                dining: bool | None = None, db: Session = Depends(get_db)):
    query = db.query(Restaurant)
    if city:
        query = query.filter(Restaurant.city == city)
    if dining:
        query = query.filter(Restaurant.dining.is_(True))
    if cuisine:
        query = query.filter(Restaurant.cuisine.ilike(f"%{cuisine}%"))
    if q:
        like = f"%{q.strip()}%"
        dish_rests = db.query(MenuItem.restaurant_id).filter(MenuItem.name.ilike(like))
        query = query.filter(or_(Restaurant.name.ilike(like), Restaurant.cuisine.ilike(like),
                                 Restaurant.id.in_(dish_rests)))
    return [s_rest(r) for r in query.order_by(Restaurant.rating.desc()).all()]


@app.get("/restaurants/{rid}")
def restaurant_detail(rid: int, db: Session = Depends(get_db)):
    r = db.get(Restaurant, rid)
    if r is None:
        raise HTTPException(404, "Restaurant not found")
    items = db.query(MenuItem).filter(MenuItem.restaurant_id == rid).order_by(MenuItem.id).all()
    return {**s_rest(r), "menu": [s_item(i) for i in items]}


@app.get("/healthy/dishes")
def healthy_dishes(city: str | None = None, max_calories: int = 500, min_protein: int = 0,
                   veg: bool = False, db: Session = Depends(get_db)):
    query = (db.query(MenuItem).join(Restaurant)
             .filter(MenuItem.calories <= max_calories, MenuItem.protein >= min_protein))
    if city:
        query = query.filter(Restaurant.city == city)
    if veg:
        query = query.filter(MenuItem.veg.is_(True))
    return [s_item(i, True) for i in query.order_by(MenuItem.calories).limit(60).all()]


# ---------------------------------------------------------------- orders
@app.post("/orders/quote")
def quote(p: QuoteIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    r = logic.price_order(db, user, p)
    return {"subtotal": r["subtotal"], "delivery_fee": r["delivery_fee"], "coupon_off": r["coupon_off"],
            "voucher_off": r["voucher_off"], "points_off": r["points_off"], "points_used": r["points_used"],
            "total": r["total"], "earn_points": r["total"] // 10}


@app.post("/orders")
def place_order(p: OrderIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    if p.payment_method not in ("wallet", "cod"):
        raise HTTPException(400, "Choose wallet or cash on delivery")
    r = logic.price_order(db, user, p)
    if p.payment_method == "wallet" and user.wallet < r["total"]:
        raise HTTPException(400, f"Wallet balance is ₹{user.wallet}. Add money or choose cash on delivery.")
    address = (p.address or user.address or f"Home, {user.city}").strip()
    discount = r["coupon_off"] + r["voucher_off"] + r["points_off"]
    order = Order(user_id=user.id, restaurant_id=r["rest"].id, subtotal=r["subtotal"],
                  delivery_fee=r["delivery_fee"], discount=discount, total=r["total"],
                  payment_method=p.payment_method, address=address, coupon=r["coupon"],
                  voucher_id=r["voucher"].id if r["voucher"] else None, points_used=r["points_used"])
    for item, qty in r["lines"]:
        order.lines.append(OrderItem(item_id=item.id, name=item.name, price=item.price, qty=qty))
    db.add(order)
    db.flush()
    if r["voucher"]:
        r["voucher"].status = "used"
    if p.payment_method == "wallet" and r["total"] > 0:
        logic.add_txn(db, user, amount=-r["total"], kind="order", description=f"Order #{order.id}")
    if r["points_used"]:
        logic.add_txn(db, user, points=-r["points_used"], kind="redeem", description=f"Used on order #{order.id}")
    earn = r["total"] // 10
    if earn:
        logic.add_txn(db, user, points=earn, kind="reward", description=f"Earned on order #{order.id}")
    db.commit()
    return s_order(order)


def own_order(db: Session, user: User, oid: int) -> Order:
    o = db.get(Order, oid)
    if o is None or o.user_id != user.id:
        raise HTTPException(404, "Order not found")
    return o


@app.get("/orders")
def my_orders(user: User = Depends(current_user), db: Session = Depends(get_db)):
    rows = db.query(Order).filter(Order.user_id == user.id).order_by(Order.id.desc()).limit(50).all()
    return [s_order(o) for o in rows]


@app.get("/orders/{oid}")
def order_detail(oid: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    return s_order(own_order(db, user, oid))


@app.get("/orders/{oid}/tracking")
def order_tracking(oid: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    return logic.tracking(own_order(db, user, oid))


@app.post("/orders/{oid}/cancel")
def cancel_order(oid: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    o = own_order(db, user, oid)
    if logic.tracking(o)["status"] != "placed":
        raise HTTPException(400, "This order is already being prepared and can't be cancelled")
    o.status = "cancelled"
    if o.payment_method == "wallet" and o.total > 0:
        logic.add_txn(db, user, amount=o.total, kind="refund", description=f"Cancelled order #{o.id}")
    if o.points_used:
        logic.add_txn(db, user, points=o.points_used, kind="refund", description=f"Points returned, order #{o.id}")
    if o.voucher_id:
        v = db.get(Voucher, o.voucher_id)
        if v and v.status == "used":
            v.status = "claimed"
    db.commit()
    return s_order(o)


@app.websocket("/ws/orders/{oid}")
async def ws_order(ws: WebSocket, oid: int, token: str = ""):
    await ws.accept()
    with SessionLocal() as db:
        user = user_from_token(db, token)
        order = db.get(Order, oid) if user else None
        if user is None or order is None or order.user_id != user.id:
            await ws.close(code=4401)
            return
    last = None
    try:
        while True:
            with SessionLocal() as db:
                order = db.get(Order, oid)
                snap = logic.tracking(order)
            if snap != last:
                await ws.send_json(snap)
                last = snap
            if snap["status"] in ("delivered", "cancelled"):
                break
            await asyncio.sleep(1)
        await ws.close()
    except WebSocketDisconnect:
        pass


# ---------------------------------------------------------------- wallet and rewards
@app.get("/wallet")
def wallet(user: User = Depends(current_user), db: Session = Depends(get_db)):
    txns = db.query(WalletTxn).filter(WalletTxn.user_id == user.id).order_by(WalletTxn.id.desc()).limit(60).all()
    return {"balance": user.wallet, "points": user.points, "coupons": [
        {"code": c, "text": f"₹{v[0]} off on orders above ₹{v[1]}" + (" (first use)" if v[2] else "")}
        for c, v in logic.COUPONS.items()], "transactions": [s_txn(t) for t in txns]}


@app.post("/wallet/topup")
def topup(p: TopupIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    # Demo top-up. Connect a payment gateway (Razorpay/Stripe) here for real money.
    logic.add_txn(db, user, amount=p.amount, kind="topup", description="Added money")
    db.commit()
    return s_user(user)


# ---------------------------------------------------------------- dining
@app.post("/reservations")
def reserve(p: ReserveIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    r = db.get(Restaurant, p.restaurant_id)
    if r is None or not r.dining:
        raise HTTPException(400, "This restaurant doesn't take reservations")
    try:
        slot = datetime.fromisoformat(p.slot).replace(tzinfo=None)
    except ValueError:
        raise HTTPException(400, "Invalid date or time")
    if slot < logic.ist_now() + timedelta(minutes=30):
        raise HTTPException(400, "Pick a time at least 30 minutes from now")
    taken = db.query(Reservation).filter(Reservation.restaurant_id == r.id, Reservation.slot == slot,
                                         Reservation.status == "confirmed").count()
    if taken >= 5:
        raise HTTPException(409, "That slot is fully booked. Try another time.")
    res = Reservation(user_id=user.id, restaurant_id=r.id, slot=slot, guests=p.guests)
    db.add(res)
    db.commit()
    return s_res(res)


@app.get("/reservations")
def my_reservations(user: User = Depends(current_user), db: Session = Depends(get_db)):
    rows = db.query(Reservation).filter(Reservation.user_id == user.id).order_by(Reservation.slot.desc()).all()
    return [s_res(r) for r in rows]


@app.post("/reservations/{rid}/cancel")
def cancel_reservation(rid: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    r = db.get(Reservation, rid)
    if r is None or r.user_id != user.id:
        raise HTTPException(404, "Reservation not found")
    r.status = "cancelled"
    db.commit()
    return s_res(r)


# ---------------------------------------------------------------- let them choose (gifting)
def new_code(db: Session) -> str:
    while True:
        code = "TB" + "".join(random.choices(string.ascii_uppercase + string.digits, k=6))
        if not db.query(Voucher).filter(Voucher.code == code).first():
            return code


@app.post("/gifts")
def send_gift(p: GiftIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    if p.recipient_city not in CITIES:
        raise HTTPException(400, "We don't deliver there yet")
    if user.wallet < p.amount:
        raise HTTPException(400, f"Wallet balance is ₹{user.wallet}. Add money first.")
    v = Voucher(code=new_code(db), sender_id=user.id, recipient_name=p.recipient_name.strip(),
                recipient_city=p.recipient_city, amount=p.amount, message=p.message.strip())
    db.add(v)
    logic.add_txn(db, user, amount=-p.amount, kind="gift", description=f"Gift voucher for {v.recipient_name}")
    db.commit()
    return s_voucher(v)


@app.get("/gifts/sent")
def gifts_sent(user: User = Depends(current_user), db: Session = Depends(get_db)):
    rows = db.query(Voucher).filter(Voucher.sender_id == user.id).order_by(Voucher.id.desc()).all()
    return [s_voucher(v) for v in rows]


@app.post("/gifts/claim")
def claim_gift(p: ClaimIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    v = db.query(Voucher).filter(Voucher.code == p.code.strip().upper()).first()
    if v is None:
        raise HTTPException(404, "Voucher code not found")
    if v.status != "sent":
        raise HTTPException(400, "This voucher was already claimed")
    if v.sender_id == user.id:
        raise HTTPException(400, "You can't claim your own gift")
    v.status, v.claimed_by = "claimed", user.id
    db.commit()
    return s_voucher(v)


@app.get("/gifts/mine")
def gifts_mine(user: User = Depends(current_user), db: Session = Depends(get_db)):
    rows = db.query(Voucher).filter(Voucher.claimed_by == user.id).order_by(Voucher.id.desc()).all()
    out = []
    for v in rows:
        sender = db.get(User, v.sender_id)
        out.append({**s_voucher(v), "from": sender.name if sender else ""})
    return out


# ---------------------------------------------------------------- support
@app.post("/support/tickets")
def create_ticket(p: TicketIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    order = own_order(db, user, p.order_id)
    t = logic.handle_ticket(db, user, order, p.issue, p.description)
    db.commit()
    return s_ticket(t)


@app.get("/support/tickets")
def my_tickets(user: User = Depends(current_user), db: Session = Depends(get_db)):
    rows = db.query(Ticket).filter(Ticket.user_id == user.id).order_by(Ticket.id.desc()).all()
    return [s_ticket(t) for t in rows]


# ---------------------------------------------------------------- arcade
DAILY_POINT_CAP = 60


@app.post("/arcade/score")
def submit_score(p: ScoreIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    today = now().replace(hour=0, minute=0, second=0, microsecond=0)
    earned = (db.query(func.coalesce(func.sum(GameScore.reward), 0))
              .filter(GameScore.user_id == user.id, GameScore.created_at >= today).scalar())
    reward = max(0, min(p.score // 5, 20, DAILY_POINT_CAP - int(earned)))
    db.add(GameScore(user_id=user.id, game=p.game, score=p.score, reward=reward))
    if reward:
        logic.add_txn(db, user, points=reward, kind="game", description=f"Bite Arcade: {p.game.replace('_', ' ')}")
    db.commit()
    return {"reward": reward, "points": user.points, "daily_cap_reached": earned + reward >= DAILY_POINT_CAP}


@app.get("/arcade/leaderboard")
def leaderboard(db: Session = Depends(get_db)):
    rows = (db.query(User.name, func.max(GameScore.score).label("best"))
            .join(GameScore, GameScore.user_id == User.id)
            .group_by(User.id, User.name).order_by(func.max(GameScore.score).desc()).limit(10).all())
    return [{"name": n, "best": b} for n, b in rows]
