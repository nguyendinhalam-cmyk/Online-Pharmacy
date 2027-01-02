from django.db import connection

def db_user_id(user):
    key = f"django-{user.pk}@local.invalid"  
    with connection.cursor() as c:
        c.execute("SELECT id FROM users WHERE email = %s", [key])
        row = c.fetchone()
        if row:
            return row[0]
        c.execute(
            "INSERT INTO users (role_id, full_name, email, password) "
            "SELECT id, %s, %s, '!' FROM roles WHERE code = %s",
            [user.get_full_name() or user.username, key, user.role.lower()],
        )
        c.execute("SELECT id FROM users WHERE email = %s", [key])
        return c.fetchone()[0]
