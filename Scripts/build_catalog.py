#!/usr/bin/env python3
"""Generate Project/Sources/catalog.4DCatalog from a compact schema description.

Field spec: name:type  types: i=longint b=bool r=real d=date aN=alpha(N) t=text.
"name>Target/relation/inverse" is a foreign key (many-to-one); the trailing "?" marks an optional key.
Derived quantities (allocated kg, order totals, stock on hand) are NOT stored; see docs/DOMAIN.md.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCHEMA = """
Supplier code:a12 name:a80 region:a60 country:a2 lat:r lon:r
Product gtin:a20 name:a120 category:a40 brand:a80 harvestFrom:i harvestTo:i listPriceEUR:r offRetrievedAt:a32 offStatus:a40 nutriscore:a2
Lot lotNo:a24 supplierID>Supplier/supplier/lots productID>Product/product/lots harvestDate:d grade:a2 quantityKg:r unitCostEUR:r status:a16 receivedDate:d
Delivery lotID>Lot/lot/deliveries receivedDate:d receivedKg:r rejectedKg:r onTime:b
Buyer code:a12 name:a80 city:a60 country:a2 lat:r lon:r
SalesOrder orderNo:a20 buyerID>Buyer/buyer/orders status:a16 requestedDate:d currency:a3 fxRate:r fxRateDate:a10 fxSource:a200 revision:i createdAt:a32 updatedAt:a32
OrderLine salesOrderID>SalesOrder/salesOrder/lines productID>Product/product/orderLines substituteProductID?>Product/substitute/substitutions position:i quantityKg:r unitPriceEUR:r
Allocation orderLineID>OrderLine/orderLine/allocations lotID>Lot/lot/allocations quantityKg:r substituted:b status:a12 allocatedAt:a32 reversedAt:a32
IssuedDocument docNo:a24 kind:a32 salesOrderID>SalesOrder/salesOrder/documents version:i issuedAt:a32 contentHash:a64 payload:t
Counter key:a32 value:i
AuditEvent entity:a24 entityRef:a40 action:a32 detail:t at:a32
ExchangeRate base:a3 quote:a3 rateDate:a10 rate:r source:a200 retrievedAt:a32 fetchedSec:i
ApiCache cacheKey:a64 source:a200 retrievedAt:a32 fetchedSec:i body:t
"""
UNIQUE = {("Supplier", "code"), ("Lot", "lotNo"), ("Buyer", "code"),
          ("SalesOrder", "orderNo"), ("IssuedDocument", "docNo"), ("Counter", "key"), ("ApiCache", "cacheKey")}
TYPES = {"i": 4, "b": 1, "r": 6, "d": 8, "t": 14}

tables = []
for tid, line in enumerate(SCHEMA.strip().splitlines(), 1):
    name, *specs = line.split()
    fields = [("ID", "i", None, False)]
    for s in specs:
        if ">" in s:
            optional = s.endswith("?>") or "?>" in s
            f, target = s.replace("?", "").split(">")
            fields.append((f, "i", target.split("/"), optional))
        else:
            f, t = s.split(":")
            fields.append((f, t, None, False))
    tables.append((tid, name, fields))

tu = lambda t: f"A{t:03d}" + "0" * 28
fu = lambda t, f: f"F{t:03d}{f:04d}" + "0" * 24
x = ['<?xml version="1.0" encoding="UTF-8"?>',
     '<!DOCTYPE base SYSTEM "http://www.4d.com/dtd/2007/base.dtd" >',
     '<base name="Provenance" uuid="B' + "0" * 31 + '" collation_locale="en-gb">',
     '  <schema name="DEFAULT_SCHEMA"/>']
for tid, name, fields in tables:
    x.append(f'  <table name="{name}" uuid="{tu(tid)}" id="{tid}">')
    for fid, (f, t, fk, optional) in enumerate(fields, 1):
        a = f'    <field name="{f}" uuid="{fu(tid, fid)}" type="{10 if t[0] == "a" else TYPES[t]}"'
        if t[0] == "a":
            a += f' limiting_length="{t[1:]}"'
        if f == "ID":
            a += ' unique="true" autosequence="true" not_null="true"'
        else:
            if (name, f) in UNIQUE:
                a += ' unique="true"'
            if not optional:
                a += ' never_null="true"'
        x.append(a + f' id="{fid}"/>')
    x.append(f'    <primary_key field_name="ID" field_uuid="{fu(tid, 1)}"/>\n  </table>')
ids = {n: t for t, n, _ in tables}
ref = lambda t, f, fn, tn: f'<field_ref uuid="{fu(t, f)}" name="{fn}"><table_ref uuid="{tu(t)}" name="{tn}"/></field_ref>'
rel = 0
for tid, name, fields in tables:
    for fid, (f, t, fk, optional) in enumerate(fields, 1):
        if fk:
            rel += 1
            target, n1, n2 = fk
            x.append(f'  <relation name_Nto1="{n1}" name_1toN="{n2}" uuid="D{rel:03d}' + "0" * 28 +
                     '" auto_load_Nto1="false" auto_load_1toN="false" integrity="reject" state="1">')
            x.append(f'    <related_field kind="source">{ref(tid, fid, f, name)}</related_field>')
            x.append(f'    <related_field kind="destination">{ref(ids[target], 1, "ID", target)}</related_field>\n  </relation>')
for tid, name, fields in tables:
    for fid, (f, t, fk, optional) in enumerate(fields, 1):
        if f == "ID" or fk or (name, f) in UNIQUE or f in ("status", "fetchedSec", "harvestDate", "lotNo"):
            uq = "true" if (f == "ID" or (name, f) in UNIQUE) else "false"
            x.append(f'  <index kind="regular" unique_keys="{uq}" uuid="C{tid:03d}{fid:04d}' + "0" * 24 + f'" type="{3 if fk else 7}">{ref(tid, fid, f, name)}</index>')
x += ['  <base_extra>', '    <journal_file journal_file_enabled="false"/>', '  </base_extra>', '</base>']
(ROOT / "Project/Sources/catalog.4DCatalog").write_text("\n".join(x) + "\n")
print(len(tables), "tables", rel, "relations")
