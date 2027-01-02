from django.core.exceptions import ValidationError

from apps.core.db import LOCK, api, run

STAFF = ("ADMIN", "STAFF")


def _log(product, batch, user, kind, qty, order_id=None):
    run("INSERT INTO inventory_transactions (product_id,batch_id,user_id,transaction_type,quantity,reference_type,reference_id) VALUES (%s,%s,%s,%s,%s,%s,%s)",
        product, batch, user, kind, qty, "order" if order_id else "receipt", order_id)


def reserve(order_id, user):
    """Giữ hàng theo FEFO: lô hết hạn trước xuất trước."""
    for item in run("SELECT id,product_id,quantity FROM order_items WHERE order_id=%s", order_id):
        need = item["quantity"]
        for b in run("SELECT id,quantity_on_hand-reserved_quantity AS free FROM product_batches WHERE product_id=%s AND is_blocked=0 AND expiry_date>CURRENT_DATE AND quantity_on_hand>reserved_quantity ORDER BY expiry_date,id" + LOCK, item["product_id"]):
            take = min(need, b["free"])
            run("UPDATE product_batches SET reserved_quantity=reserved_quantity+%s WHERE id=%s", take, b["id"])
            run("INSERT INTO order_item_batches (order_item_id,batch_id,quantity_allocated,quantity_reserved) VALUES (%s,%s,%s,%s)", item["id"], b["id"], take, take)
            _log(item["product_id"], b["id"], user, "reserve", take, order_id)
            need -= take
            if not need:
                break
        if need:
            raise ValidationError("Không đủ tồn kho còn hạn.")


def settle(order_id, user, sold):
    """sold=True: xuất kho; False: nhả hàng đã giữ."""
    rows = run("SELECT a.id,a.batch_id,a.quantity_reserved AS q,i.product_id,b.expiry_date<=CURRENT_DATE OR b.is_blocked=1 AS bad FROM order_item_batches a JOIN order_items i ON i.id=a.order_item_id JOIN product_batches b ON b.id=a.batch_id WHERE i.order_id=%s AND a.quantity_reserved>0", order_id)
    for r in rows:
        if sold and r["bad"]:
            raise ValidationError("Có lô đã hết hạn hoặc bị khóa, hãy hủy và tạo lại đơn.")
        run("UPDATE product_batches SET reserved_quantity=reserved_quantity-%s, quantity_on_hand=quantity_on_hand-%s WHERE id=%s", r["q"], r["q"] if sold else 0, r["batch_id"])
        run("UPDATE order_item_batches SET quantity_reserved=0, quantity_picked=%s WHERE id=%s", r["q"] if sold else 0, r["id"])
        _log(r["product_id"], r["batch_id"], user, "sale_out" if sold else "release", r["q"], order_id)


@api(*STAFF)
def batches(request, user):
    if request.method == "POST":
        p = request.POST
        product, qty = int(p["product_id"]), int(p["quantity"])
        if qty <= 0 or not p["batch_number"].strip():
            raise ValidationError("Số lô và số lượng không hợp lệ.")
        if not run("SELECT 1 AS ok FROM products WHERE id=%s", product) or run("SELECT 1 AS ok FROM product_batches WHERE product_id=%s AND batch_number=%s", product, p["batch_number"]):
            raise ValidationError("Sản phẩm không tồn tại hoặc trùng số lô.")
        from django.utils.dateparse import parse_date
        expiry = parse_date(p["expiry_date"])
        if not expiry:
            raise ValidationError("Hạn dùng dạng YYYY-MM-DD.")
        batch = run("INSERT INTO product_batches (product_id,batch_number,quantity_received,quantity_on_hand,expiry_date) VALUES (%s,%s,%s,%s,%s)", product, p["batch_number"].strip(), qty, qty, expiry)
        _log(product, batch, user, "purchase_in", qty)
        return {"id": batch}
    return run("SELECT id,product_id,batch_number,quantity_on_hand,reserved_quantity,expiry_date,is_blocked FROM product_batches ORDER BY expiry_date LIMIT 200")
