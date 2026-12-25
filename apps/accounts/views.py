from django.shortcuts import render, redirect
from django.contrib.auth import authenticate, login, logout
from django.contrib import messages
from .models import User

def register_view(request):
    if request.method == 'POST':
        username = request.POST.get('username')
        email = request.POST.get('email')
        password = request.POST.get('password')
        
        if User.objects.filter(username=username).exists():
            messages.error(request, 'Tên đăng nhập đã tồn tại!')
            return redirect('accounts:register')
            
        User.objects.create_user(username=username, email=email, password=password, role=User.Role.CUSTOMER)
        messages.success(request, 'Đăng ký thành công! Vui lòng đăng nhập.')
        return redirect('accounts:login')
    return render(request, 'frontend/accounts/register.html')

def login_view(request):
    if request.method == 'POST':
        username = request.POST.get('username')
        password = request.POST.get('password')
        user = authenticate(request, username=username, password=password)
        
        if user is not None:
            login(request, user)
            if user.is_admin:
                return redirect('core:admin_dashboard') # Sửa tên URL theo thực tế của nhóm
            elif user.is_pharmacist:
                return redirect('prescriptions:pharmacist_list')
            elif user.is_staff_member:
                return redirect('inventory:list')
            return redirect('core:home')
        else:
            messages.error(request, 'Sai tài khoản hoặc mật khẩu!')
    return render(request, 'frontend/accounts/login.html')

def logout_view(request):
    logout(request)
    return redirect('accounts:login')