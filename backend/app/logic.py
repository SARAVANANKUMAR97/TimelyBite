"""Business rules: pricing, order tracking, support automation."""
import os
from datetime import timedelta

from fastapi import HTTPException
from sqlalchemy.orm import Session

from .models import MenuItem, Order, Restaurant, Ticket, User, Voucher, WalletTxn, now

# Demo clock: each delivery stage lasts this many seconds (placed -> preparing -> on the way -> delivered).
STAGE_SECONDS = int(os.getenv("ORDER_STAGE_SECONDS", "20"))

# code -> (flat discount in rupees, minimum subtotal, one use per user)
COUPONS = {
    "WELCOME50": (50, 199, True),
    "TIMELY20": (20, 149, False),
}

STAGES = ["placed", "preparing", "out_for_delivery", "delivered"]
STAGE_LABELS = {
    "placed": "Order placed",
    "preparing": "Preparing your food",
    "out_for_delivery": "On the way",
    "delivered": "Delivered",
    "cancelled": "Cancelled",
}


def ist_now():
    return now() + timedelta(hours=5, minutes=30)


def add_txn(db: Session, user: User, amount=0, points=0, kind="misc", description=""):
    user.wallet += amount
    user.points += points
    db.add(WalletTxn(user_id=user.id, amount=amount, points=points, kind=kind, description=description))


def tracking(order: Order) -> dict:
    if order.status == "cancelled":
        return {"order_id": order.id, "status": "cancelled", "label": STAGE_LABELS["cancelled"],
                "stage": -1, "progress": 0.0, "eta_min": 0}
    t = (now() - order.created_at).total_seconds()
    T = max(STAGE_SECONDS, 1)
    stage = min(int(t // T), 3)
    progress = 0.0
    if stage == 2:
        progress = (t - 2 * T) / T
    elif stage == 3:
        progress = 1.0
    eta = 0 if stage == 3 else max(1, round((3 * T - t) / T * 10))  # demo: 10 "minutes" per stage
    name = STAGES[stage]
    return {"order_id": order.id, "status": name, "label": STAGE_LABELS[name], "stage": stage,
            "progress": round(progress, 2), "eta_min": eta}


def price_order(db: Session, user: User, p) -> dict:
    """Validate a cart and compute totals. `p` is an OrderIn/QuoteIn payload."""
    rest = db.get(Restaurant, p.restaurant_id)
    if rest is None:
        raise HTTPException(404, "Restaurant not found")
    if not p.items:
        raise HTTPException(400, "Your cart is empty")
    subtotal, lines = 0, []
    for line in p.items:
        item = db.get(MenuItem, line.item_id)
        if item is None or item.restaurant_id != rest.id:
            raise HTTPException(400, "An item in your cart is not available at this restaurant")
        if not 1 <= line.qty <= 20:
            raise HTTPException(400, "Quantity must be between 1 and 20")
        subtotal += item.price * line.qty
        lines.append((item, line.qty))

    fee = 0 if subtotal >= 499 else 30
    remaining = subtotal + fee
    coupon_off = 0
    coupon = (p.coupon or "").strip().upper() or None
    if coupon:
        rule = COUPONS.get(coupon)
        if rule is None:
            raise HTTPException(400, "Invalid coupon code")
        flat, minimum, once = rule
        if subtotal < minimum:
            raise HTTPException(400, f"{coupon} needs a minimum order of ₹{minimum}")
        if once and db.query(Order).filter(Order.user_id == user.id, Order.coupon == coupon,
                                           Order.status != "cancelled").count():
            raise HTTPException(400, f"{coupon} was already used")
        coupon_off = min(flat, remaining)
        remaining -= coupon_off

    voucher, voucher_off = None, 0
    if p.voucher_id:
        voucher = db.get(Voucher, p.voucher_id)
        if voucher is None or voucher.claimed_by != user.id or voucher.status != "claimed":
            raise HTTPException(400, "This voucher can't be used")
        if voucher.recipient_city.lower() != rest.city.lower():
            raise HTTPException(400, f"This voucher works only with restaurants in {voucher.recipient_city}")
        voucher_off = min(voucher.amount, remaining)
        remaining -= voucher_off

    points_used, points_off = 0, 0
    if p.use_points:
        if p.use_points % 100 != 0 or p.use_points > user.points:
            raise HTTPException(400, "Use points in multiples of 100, up to your balance")
        points_off = min(p.use_points // 10, remaining)
        points_used = points_off * 10  # only spend what's needed
        remaining -= points_off

    return dict(rest=rest, lines=lines, subtotal=subtotal, delivery_fee=fee, coupon=coupon,
                coupon_off=coupon_off, voucher=voucher, voucher_off=voucher_off,
                points_used=points_used, points_off=points_off, total=remaining)


SUPPORT_ISSUES = {"late_delivery", "missing_item", "wrong_item", "quality", "other"}


def handle_ticket(db: Session, user: User, order: Order, issue: str, description: str) -> Ticket:
    if issue not in SUPPORT_ISSUES:
        raise HTTPException(400, "Unknown issue type")
    if tracking(order)["status"] != "delivered":
        raise HTTPException(400, "You can raise an issue once the order is delivered")
    if db.query(Ticket).filter(Ticket.order_id == order.id).count():
        raise HTTPException(409, "An issue was already raised for this order")

    recent = db.query(Ticket).filter(Ticket.user_id == user.id,
                                     Ticket.created_at > now() - timedelta(days=30)).count()
    ticket = Ticket(user_id=user.id, order_id=order.id, issue=issue, description=description[:500])
    if issue == "other" or recent >= 3:
        ticket.status = "under_review"
        ticket.resolution = "Our team will review this within 24 hours."
    elif issue == "late_delivery":
        refund = order.delivery_fee
        ticket.status = "resolved"
        ticket.refund = refund
        ticket.resolution = f"Sorry for the delay. ₹{refund} delivery fee refunded and 50 points added."
        add_txn(db, user, amount=refund, points=50, kind="refund", description=f"Late delivery, order #{order.id}")
    else:
        refund = min(order.total, round(order.subtotal * 0.5), 300)
        ticket.status = "resolved"
        ticket.refund = refund
        ticket.resolution = f"Sorry about that. ₹{refund} refunded to your wallet."
        add_txn(db, user, amount=refund, kind="refund", description=f"Refund for order #{order.id}")
    db.add(ticket)
    return ticket
