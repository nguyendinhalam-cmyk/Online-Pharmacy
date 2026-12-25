# Git workflow

Nhánh chính:
- `main`: phiên bản ổn định.
- `dev`: tích hợp chức năng.
- `feature/frontend`: thành viên 1.
- `feature/backend`: thành viên 2.
- `feature/analytics`: thành viên 3.

Quy trình:
1. Pull branch `dev`.
2. Cập nhật branch feature của mình từ `dev`.
3. Code và kiểm tra.
4. Commit, push branch feature.
5. Tạo Pull Request vào `dev`.
6. Review và kiểm thử trước khi merge.
7. Chỉ merge `dev` vào `main` khi phiên bản ổn định.
