from django.core.validators import MinValueValidator
from django.db import models
from django.utils.text import slugify


class Category(models.Model):
    name = models.CharField("Tên danh mục", max_length=150)
    is_active = models.BooleanField(default=True)

    class Meta:
        db_table = "categories"
        managed = False  # Bảng do database/schema.sql tạo
        ordering = ["name"]

    def __str__(self):
        return self.name


class Manufacturer(models.Model):
    name = models.CharField("Tên nhà sản xuất", max_length=190)

    class Meta:
        db_table = "manufacturers"
        managed = False
        ordering = ["name"]

    def __str__(self):
        return self.name


class Product(models.Model):
    class Type(models.TextChoices):
        PRESCRIPTION = "prescription", "Thuốc kê đơn"
        OTC = "otc", "Thuốc không kê đơn (OTC)"
        SUPPLEMENT = "supplement", "Thực phẩm chức năng"
        HEALTHCARE = "healthcare", "Chăm sóc sức khỏe"
        DEVICE = "medical_device", "Thiết bị y tế"

    class Status(models.TextChoices):
        DRAFT = "draft", "Nháp"
        ACTIVE = "active", "Đang bán"
        INACTIVE = "inactive", "Tạm ngừng"
        ARCHIVED = "archived", "Lưu trữ"

    category = models.ForeignKey(Category, models.PROTECT, verbose_name="Danh mục")
    manufacturer = models.ForeignKey(Manufacturer, models.SET_NULL, null=True, blank=True, verbose_name="Nhà sản xuất")
    sku = models.CharField("Mã SKU", max_length=80, unique=True)
    barcode = models.CharField("Mã vạch", max_length=100, unique=True, null=True, blank=True)
    name = models.CharField("Tên sản phẩm", max_length=255)
    slug = models.SlugField(max_length=280, unique=True, editable=False)
    product_type = models.CharField("Loại", max_length=20, choices=Type.choices)
    is_prescription = models.BooleanField(default=False, editable=False)
    price = models.DecimalField("Giá bán", max_digits=15, decimal_places=2, validators=[MinValueValidator(0)])
    compare_at_price = models.DecimalField("Giá niêm yết", max_digits=15, decimal_places=2, null=True, blank=True, validators=[MinValueValidator(0)])
    unit = models.CharField("Đơn vị", max_length=50, default="Hộp")
    dosage_form = models.CharField("Dạng bào chế", max_length=100, null=True, blank=True)
    strength = models.CharField("Hàm lượng", max_length=100, null=True, blank=True)
    packaging = models.CharField("Quy cách", max_length=150, null=True, blank=True)
    registration_number = models.CharField("Số đăng ký", max_length=120, null=True, blank=True)
    active_ingredient_summary = models.TextField("Hoạt chất", null=True, blank=True)
    short_description = models.CharField("Mô tả ngắn", max_length=500, null=True, blank=True)
    description = models.TextField("Mô tả", null=True, blank=True)
    usage_instructions = models.TextField("Cách dùng", null=True, blank=True)
    warnings = models.TextField("Cảnh báo", null=True, blank=True)
    contraindications = models.TextField("Chống chỉ định", null=True, blank=True)
    estimated_days_of_use = models.PositiveSmallIntegerField("Số ngày dùng ước tính", null=True, blank=True, validators=[MinValueValidator(1)])
    is_chronic = models.BooleanField("Thuốc mạn tính", default=False)
    status = models.CharField("Trạng thái", max_length=10, choices=Status.choices, default=Status.DRAFT)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    deleted_at = models.DateTimeField(null=True, blank=True, editable=False)

    class Meta:
        db_table = "products"
        managed = False
        ordering = ["-id"]

    def __str__(self):
        return self.name

    def save(self, *args, **kwargs):
        self.is_prescription = self.product_type == self.Type.PRESCRIPTION
        if not self.slug:
            base = slugify(self.name.replace("đ", "d").replace("Đ", "D"))[:260] or "san-pham"
            slug, i = base, 2
            while Product.objects.filter(slug=slug).exists():
                slug, i = f"{base}-{i}", i + 1
            self.slug = slug
        super().save(*args, **kwargs)
