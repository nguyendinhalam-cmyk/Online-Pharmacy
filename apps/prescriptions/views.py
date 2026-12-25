from apps.accounts.decorators import role_required
from apps.accounts.models import User

@role_required(allowed_roles=[User.Role.PHARMACIST, User.Role.ADMIN])
def approve_prescription(request, pk):
    ...