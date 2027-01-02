from django import forms

MAX_SIZE = 5 * 1024 * 1024
SIGNATURES = {b"\xff\xd8\xff": ("jpg", "image/jpeg"), b"\x89PNG\r\n\x1a\n": ("png", "image/png"), b"%PDF-": ("pdf", "application/pdf")}


class UploadForm(forms.Form):
    file = forms.FileField(label="Ảnh/PDF đơn thuốc")
    customer_note = forms.CharField(label="Ghi chú", required=False, max_length=1000, widget=forms.Textarea)

    def clean_file(self):
        f = self.cleaned_data["file"]
        if f.size > MAX_SIZE:
            raise forms.ValidationError("Tệp tối đa 5 MB.")
        head = f.read(8)
        f.seek(0)
        for signature, kind in SIGNATURES.items():
            if head.startswith(signature):
                f.ext, f.mime = kind
                return f
        raise forms.ValidationError("Chỉ nhận JPG, PNG hoặc PDF.")
