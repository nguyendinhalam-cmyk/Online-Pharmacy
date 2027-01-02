from django.core.exceptions import ValidationError

from .db import LOCK, api, one, run


def _mine(request, user, pk):
    c = one("SELECT * FROM chat_conversations WHERE id=%s" + LOCK, pk)
    pharmacist = request.user.role == "PHARMACIST"
    if user != c["customer_id"] and not (pharmacist and c["pharmacist_id"] in (None, user)):
        raise ValidationError("Bạn không có quyền xem cuộc trò chuyện này.")
    return c


@api()
def conversations(request, user):
    if request.method == "POST":
        return {"id": run("INSERT INTO chat_conversations (customer_id,subject,status) VALUES (%s,%s,'waiting')", user, request.POST["subject"][:190])}
    if request.user.role == "PHARMACIST":
        return run("SELECT id,subject,status FROM chat_conversations WHERE pharmacist_id=%s OR pharmacist_id IS NULL ORDER BY id DESC", user)
    return run("SELECT id,subject,status FROM chat_conversations WHERE customer_id=%s ORDER BY id DESC", user)


@api()
def messages(request, user, pk):
    c = _mine(request, user, pk)
    if request.method == "POST":
        text = request.POST["text"].strip()
        if not text or len(text) > 2000 or c["status"] == "closed":
            raise ValidationError("Tin nhắn trống, quá dài hoặc cuộc trò chuyện đã đóng.")
        if user != c["customer_id"]:
            run("UPDATE chat_conversations SET pharmacist_id=%s, status='open', first_response_at=COALESCE(first_response_at,CURRENT_TIMESTAMP) WHERE id=%s", user, pk)
        run("INSERT INTO chat_messages (conversation_id,sender_id,message_text) VALUES (%s,%s,%s)", pk, user, text)
        run("UPDATE chat_conversations SET last_message_at=CURRENT_TIMESTAMP WHERE id=%s", pk)
    return run("SELECT sender_id,message_text,created_at FROM chat_messages WHERE conversation_id=%s ORDER BY id", pk)
