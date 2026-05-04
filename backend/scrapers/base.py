"""Base scraper class with common utilities."""
import re
from dataclasses import dataclass
from typing import Optional


@dataclass
class PriceEntry:
    """A single product price entry from a platform."""
    platform_id: str
    platform_name: str
    product_name: str
    price: float          # in ₹
    mrp: Optional[float]  # original MRP if discounted
    quantity: float       # in base unit (g, ml, units)
    display_quantity: str # e.g., "1 kg", "500 ml"
    unit: str            # base unit: "g", "ml", "unit"
    price_per_unit: float # price per g/ml/unit
    in_stock: bool
    image_url: str
    product_url: str      # deep link to product page
    brand: str

    def to_dict(self):
        return {
            "platform_id": self.platform_id,
            "platform_name": self.platform_name,
            "product_name": self.product_name,
            "price": self.price,
            "mrp": self.mrp,
            "quantity": self.quantity,
            "display_quantity": self.display_quantity,
            "unit": self.unit,
            "price_per_unit": self.price_per_unit,
            "in_stock": self.in_stock,
            "image_url": self.image_url,
            "product_url": self.product_url,
            "brand": self.brand,
        }


def parse_quantity(text: str) -> tuple[float, str, str]:
    """
    Parse quantity from product name/description.
    Returns (quantity_in_base_unit, base_unit, display_quantity).
    e.g., "1 kg" -> (1000, "g", "1 kg")
          "500 g" -> (500, "g", "500 g")
          "1 L"   -> (1000, "ml", "1 L")
          "200 ml" -> (200, "ml", "200 ml")
          "6 pcs"  -> (6, "unit", "6 pcs")
    """
    text = text.lower().strip()
    
    patterns = [
        # kg variants
        (r'(\d+(?:\.\d+)?)\s*kg', lambda m: (float(m.group(1)) * 1000, "g", f"{m.group(1)} kg")),
        (r'(\d+(?:\.\d+)?)\s*kgs', lambda m: (float(m.group(1)) * 1000, "g", f"{m.group(1)} kg")),
        # grams
        (r'(\d+(?:\.\d+)?)\s*(?:gm|gms|g)\b', lambda m: (float(m.group(1)), "g", f"{m.group(1)} g")),
        # litres
        (r'(\d+(?:\.\d+)?)\s*(?:ltr|litre|liter|l)\b', lambda m: (float(m.group(1)) * 1000, "ml", f"{m.group(1)} L")),
        # ml
        (r'(\d+(?:\.\d+)?)\s*ml', lambda m: (float(m.group(1)), "ml", f"{m.group(1)} ml")),
        # pieces / pack
        (r'(\d+)\s*(?:pcs|pieces|pc|units|pack|packs)\b', lambda m: (float(m.group(1)), "unit", f"{m.group(1)} pcs")),
        # N x weight (multipack)
        (r'(\d+)\s*[x×]\s*(\d+(?:\.\d+)?)\s*(?:gm|gms|g)\b', lambda m: (float(m.group(1)) * float(m.group(2)), "g", f"{m.group(1)}x{m.group(2)} g")),
        (r'(\d+)\s*[x×]\s*(\d+(?:\.\d+)?)\s*ml', lambda m: (float(m.group(1)) * float(m.group(2)), "ml", f"{m.group(1)}x{m.group(2)} ml")),
    ]
    
    for pattern, extractor in patterns:
        match = re.search(pattern, text)
        if match:
            return extractor(match)
    
    # Default: assume 1 unit
    return (1.0, "unit", "1 unit")
