from django import forms

from .models import Product
from .services import publish_errors


class ProductForm(forms.ModelForm):
    class Meta:
        model = Product
        exclude = []  # các field editable=False tự bị loại

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        for field in self.fields.values():
            widget = field.widget
            if isinstance(widget, forms.CheckboxInput):
                widget.attrs["class"] = "form-check-input"
            elif isinstance(widget, forms.Select):
                widget.attrs["class"] = "form-select"
            else:
                widget.attrs["class"] = "form-control"
            if isinstance(widget, forms.Textarea):
                widget.attrs["rows"] = 3

    def clean_sku(self):
        return self.cleaned_data["sku"].strip().upper()

    def clean(self):
        data = super().clean()
        for field, message in publish_errors(data).items():
            self.add_error(field, message)
        return data
