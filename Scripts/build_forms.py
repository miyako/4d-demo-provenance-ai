#!/usr/bin/env python3
"""Generate every .4DForm in Project/Sources/Forms.

Object-name prefixes drive theming in cs.Shell.applyTheme(): bg_, side_, card_, navbar_, navt_, stx_, smu_,
tx_, mu_, ac_, lb_ (list boxes), dd_ (drop-downs), btn_ (buttons), in_ (inputs).
Printed document forms (Doc*) use fixed colours and never follow the screen theme.
"""
import json
from pathlib import Path

FORMS = Path(__file__).resolve().parents[1] / "Project/Sources/Forms"
CLICK = ["onClick"]


class Page(dict):
    def add(self, name, type_, x, y, w, h, **kw):
        if type_ == "input":
            kw.setdefault("multiline", "yes" if kw.get("wordwrap") == "normal" else "no")
        self[name] = dict(type=type_, left=x, top=y, width=w, height=h, **kw)

    def rect(self, name, x, y, w, h, **kw):
        kw.setdefault("borderRadius", 10)
        self.add(name, "rectangle", x, y, w, h, **kw)

    def text(self, name, x, y, w, h, text, size=13, bold=False, **kw):
        if bold:
            kw["fontWeight"] = "bold"
        self.add(name, "text", x, y, w, h, text=text, fontSize=size, **kw)

    def bound(self, name, x, y, w, h, expr, size=13, bold=False, **kw):
        """Read-only, borderless value bound to the form."""
        if bold:
            kw["fontWeight"] = "bold"
        self.add(name, "input", x, y, w, h, dataSource=expr, fontSize=size, enterable=False, focusable=False,
                 borderStyle="none", hideFocusRing=True, fill="transparent", scrollbarVertical="hidden", **kw)

    def field(self, name, x, y, w, h, expr, hint="text", **kw):
        kw.setdefault("events", ["onDataChange"])
        self.add(name, "input", x, y, w, h, dataSource=expr, dataSourceTypeHint=hint, **kw)

    def button(self, name, x, y, w, h, text, **kw):
        self.add(name, "button", x, y, w, h, text=text, events=CLICK, **kw)

    def drop(self, name, x, y, w, expr):
        self.add(name, "dropdown", x, y, w, 24, dataSource=expr, dataSourceTypeHint="object", events=["onClick", "onDataChange"])

    def list(self, name, x, y, w, h, source, current, cols):
        # Column widths must leave room for the 15px scroll bar reserve, or the list shows a permanent horizontal bar.
        avail = w - 18
        total = sum(width for _, _, width in cols)
        if total > avail:
            cols = [(key, title, int(width * avail / total)) for key, title, width in cols]
        # Column titles are drawn as text objects ("mu_" prefix, themed by applyTheme) above a list with native
        # headers hidden: 4D's native header keeps light text on a light band in dark mode, so it cannot be themed.
        hdr = 22
        self.add(name, "listbox", x, y + hdr, w, h - hdr, listboxType="collection", dataSource=source, currentItemSource=current,
                 selectionMode="single", resizingMode="legacy", rowHeight="24px", scrollbarHorizontal="automatic",
                 borderStyle="none", showHeaders=False, events=["onSelectionChange", "onDoubleClick", "onClick"],
                 columns=[dict(name=f"{name}_c{i}", dataSource=f"This.{key}", width=width, minWidth=20, truncateMode="none",
                               enterable=False, verticalAlign="middle", header=dict(name=f"{name}_h{i}", text=title))
                          for i, (key, title, width) in enumerate(cols)])
        cx = x
        for i, (_, title, width) in enumerate(cols):
            self.text(f"mu_{name}_t{i}", cx + 6, y + 3, max(width - 10, 20), 16, title, 11, True)
            cx += width

def save(name, pages, width, height, **extra):
    d = FORMS / name
    d.mkdir(parents=True, exist_ok=True)
    form = {"$4d": {"version": "1", "kind": "form"}, "width": width, "height": height, "windowTitle": "Provenance",
            "destination": "detailScreen", "windowSizingX": "fixed", "windowSizingY": "fixed",
            "rightMargin": 0, "bottomMargin": 0, "menuBar": "Menu Bar #1", "pages": [{"objects": {}}] + [{"objects": p} for p in pages]}
    form.update(extra)
    # Printed forms need explicit print markers so the print engine sizes each band to the form height.
    form.update({"markerHeader": 0, "markerBody": height, "markerBreak": height, "markerFooter": height})
    (d / "form.4DForm").write_text(json.dumps(form, indent="\t", ensure_ascii=False) + "\n")


# ------------------------------------------------------------------ printed documents (fixed palette)
def doc_style(p):
    for o in p.values():
        o.setdefault("stroke", "#17252E")
    return p


head = Page()
head.rect("rule", 0, 0, 515, 0, borderRadius=0, stroke="#17252E", fill="transparent")
head.bound("title", 0, 8, 515, 26, "Form.title", 18, True, stroke="#17252E")
head.bound("number", 0, 40, 300, 16, "Form.number", 11, True, stroke="#17252E")
head.bound("meta", 0, 58, 515, 14, "Form.meta", 9, stroke="#5F717D")
head.bound("buyer", 0, 74, 515, 14, "Form.buyer", 10, stroke="#17252E")
head.bound("pageLabel", 300, 40, 215, 16, "Form.pageLabel", 9, stroke="#5F717D")
save("DocHead", [doc_style(head)], 515, 104)

row = Page()
row.bound("c1", 0, 3, 176, 14, "Form.c1", 9, stroke="#17252E")
row.bound("c2", 178, 3, 158, 14, "Form.c2", 9, stroke="#17252E")
row.bound("c3", 338, 3, 128, 14, "Form.c3", 9, stroke="#17252E")
row.bound("c4", 468, 3, 47, 14, "Form.c4", 9, stroke="#17252E")
save("DocRow", [doc_style(row)], 515, 20)

section = Page()
section.rect("band", 0, 4, 515, 20, borderRadius=0, fill="#E6ECEF", stroke="transparent")
section.bound("c1", 6, 8, 505, 14, "Form.c1", 10, True, stroke="#17252E")
save("DocSection", [doc_style(section)], 515, 28)

note = Page()
note.bound("c1", 0, 2, 515, 30, "Form.c1", 8, wordwrap="normal", stroke="#5F717D")
save("DocNote", [doc_style(note)], 515, 34)

foot = Page()
foot.bound("c1", 0, 4, 300, 12, "Form.docNo", 8, stroke="#5F717D")
foot.bound("pageLabel", 300, 4, 215, 12, "Form.pageLabel", 8, stroke="#5F717D")
save("DocFoot", [doc_style(foot)], 515, 20)

# ------------------------------------------------------------------ application shell (1280 x 800)
chrome = Page()
chrome.rect("bg_page", 0, 0, 1280, 800, borderRadius=0, sizingX="fixed")
chrome.rect("side_bar", 0, 0, 200, 800, borderRadius=0)
chrome.text("stx_brand", 18, 16, 170, 26, "Provenance", 22, True)
chrome.bound("smu_coop", 14, 44, 180, 18, "Form.coopName", 11)
NAV = ["Overview", "Exchange", "Suppliers", "Seasons", "Orders", "Documents", "Settings"]
for i, label in enumerate(NAV, 1):
    y = 80 + (i - 1) * 38
    chrome.rect(f"navbar_{i}", 0, y, 4, 32, borderRadius=0)
    chrome.text(f"navt_{i}", 22, y + 7, 160, 20, label, 14)
    chrome.button(f"nav_{i}", 8, y, 184, 32, "", style="custom", focusable=False)
chrome.button("btn_tour", 16, 372, 168, 28, "Guided walkthrough")
chrome.bound("stx_tourtitle", 12, 410, 176, 40, "Form.tourTitle", 13, True, wordwrap="normal")
chrome.bound("smu_tourtext", 12, 452, 176, 180, "Form.tourText", 12, wordwrap="normal")
chrome.button("btn_tourdo", 16, 640, 168, 28, "Do it for me")
chrome.button("btn_tourback", 16, 682, 80, 28, "Back")
chrome.button("btn_tournext", 104, 682, 80, 28, "Next")
chrome.button("btn_tourend", 16, 716, 168, 28, "End walkthrough")
chrome.bound("tx_title", 232, 12, 660, 30, "Form.title", 22, True)
chrome.bound("mu_crumb", 232, 46, 660, 18, "Form.crumb", 12)
chrome.field("in_global", 912, 20, 252, 22, "Form.globalText", placeholder="Search suppliers, products, lots, orders")
chrome.button("btn_global", 1172, 17, 92, 28, "Search")
chrome.bound("smu_status", 232, 772, 1020, 18, "Form.status", 11)

pages = [Page() for _ in range(7)]

# 1 Overview
a = pages[0]
labels = ["Open orders", "Allocated kg (open orders)", "Free stock kg (released lots)", "Exceptions to resolve"]
for i, label in enumerate(labels):
    x = 232 + i * 258
    a.rect(f"card_k{i+1}", x, 76, 248, 84)
    a.text(f"mu_k{i+1}", x + 14, 86, 220, 18, label, 12)
    a.bound(f"tx_k{i+1}", x + 12, 108, 232, 40, f"Form.tile{i+1}", 22, True)
a.rect("card_orders", 232, 176, 660, 586)
a.text("tx_hord", 248, 188, 500, 20, "Sales orders — select one to work on it", 14, True)
a.list("lb_overview", 244, 216, 636, 540, "Form.orders", "Form.order",
       [("orderNo", "Order", 120), ("buyer", "Buyer", 190), ("status", "Status", 120), ("requestedDate", "Requested", 110), ("kg", "Kg", 96)])
a.rect("card_side", 910, 176, 354, 586)
a.text("tx_hfx", 926, 188, 320, 20, "Exchange rate and weather", 14, True)
a.bound("tx_fx", 926, 216, 322, 92, "Form.fxText", 12, multiline="yes", wordwrap="normal")
a.bound("tx_wx", 926, 318, 322, 170, "Form.weatherText", 12, multiline="yes", wordwrap="normal")
a.button("btn_refresh", 926, 690, 322, 28, "Refresh external feeds")
a.bound("mu_feedmsg", 926, 724, 322, 30, "Form.feedMessage", 10, multiline="yes", wordwrap="normal")

# 2 Exchange
b = pages[1]
b.text("mu_q", 232, 76, 200, 18, "Search products", 12)
b.field("in_text", 232, 96, 260, 22, "Form.searchText", placeholder="name, brand or category")
b.drop("dd_category", 506, 96, 200, "Form.ddCategory")
b.button("btn_search", 718, 94, 100, 26, "Search")
b.list("lb_products", 232, 132, 572, 250, "Form.products", "Form.product",
       [("name", "Product", 220), ("category", "Category", 110), ("freeKg", "Free kg", 90), ("bestCostEUR", "Best €/kg", 80), ("listPriceEUR", "List €/kg", 72)])
b.list("lb_lots", 232, 400, 1032, 296, "Form.lots", "Form.lot",
       [("lotNo", "Lot", 110), ("product", "Product", 200), ("supplier", "Supplier", 280), ("region", "Region", 130),
        ("harvestDate", "Harvested", 100), ("grade", "Grade", 60), ("freeKg", "Free kg", 110), ("unitCostEUR", "€/kg", 42)])
b.rect("card_pinfo", 820, 132, 444, 250)
b.bound("tx_pinfo", 836, 144, 412, 180, "Form.productInfo", 12, multiline="yes", wordwrap="normal")
b.button("btn_compare", 836, 330, 200, 28, "Compare suppliers")
b.button("btn_off", 1046, 330, 206, 28, "Enrich from Open Food Facts")

# 3 Suppliers
c = pages[2]
c.text("mu_cp", 232, 76, 200, 18, "Product", 12)
c.drop("dd_cproduct", 232, 96, 300, "Form.ddCProduct")
c.text("mu_cb", 552, 76, 260, 18, "Buyer (for distance)", 12)
c.drop("dd_cbuyer", 552, 96, 300, "Form.ddBuyer")
c.button("btn_recompare", 872, 94, 140, 26, "Compare")
c.list("lb_suppliers", 232, 132, 1032, 290, "Form.suppliers", "Form.supplier",
       [("name", "Supplier", 250), ("region", "Region", 130), ("country", "Country", 60), ("freeKg", "Free kg", 100), ("costNote", "Price", 110),
        ("onTimeRate", "On time", 84), ("rejectRate", "Rejected", 84), ("distanceKm", "km", 70), ("score", "Score", 74)])
c.rect("card_sdetail", 232, 436, 640, 296)
c.bound("tx_sinfo", 248, 450, 606, 270, "Form.supplierInfo", 12, multiline="yes", wordwrap="normal")
c.rect("card_forecast", 888, 436, 376, 296)
c.button("btn_forecast", 904, 448, 344, 28, "Seven-day forecast for the supplier region")
c.bound("tx_forecast", 904, 486, 344, 240, "Form.forecastText", 12, multiline="yes", wordwrap="normal")

# 4 Seasons
d = pages[3]
d.text("mu_season", 232, 76, 900, 18, "Harvest windows (product) and lots harvested per month, 2026", 12)
months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
cols = [("name", "Product", 230)] + [(f"m{i+1}", months[i], 66) for i in range(12)]
d.list("lb_calendar", 232, 104, 1032, 380, "Form.calendar", "Form.calendarRow", cols)
d.rect("card_season", 232, 500, 1032, 232)
d.bound("tx_season", 248, 514, 1000, 200, "Form.seasonNote", 12, multiline="yes", wordwrap="normal")

# 5 Orders
e = pages[4]
e.list("lb_orders_all", 232, 76, 1032, 250, "Form.orders", "Form.order",
       [("orderNo", "Order", 120), ("buyer", "Buyer", 230), ("status", "Status", 130), ("requestedDate", "Requested", 120), ("kg", "Kg", 110), ("totalEUR", "Total €", 130)])
e.rect("card_oinfo", 232, 340, 500, 422)
e.bound("tx_oinfo", 248, 354, 470, 300, "Form.orderInfo", 12, multiline="yes", wordwrap="normal")
e.bound("tx_plan", 248, 600, 470, 152, "Form.planText", 11, multiline="yes", wordwrap="normal")
e.button("btn_neworder", 748, 340, 250, 28, "New sample order (selected buyer)")
e.button("btn_confirm", 748, 378, 250, 28, "Confirm")
e.button("btn_allocate", 748, 410, 250, 28, "Allocate stock")
e.button("btn_dispatch", 748, 442, 250, 28, "Dispatch")
e.button("btn_close", 748, 474, 250, 28, "Close")
e.button("btn_cancel", 748, 506, 250, 28, "Cancel order")
e.button("btn_docconf", 1008, 378, 256, 28, "Issue order confirmation")
e.button("btn_docalloc", 1008, 410, 256, 28, "Issue allocation note")
e.button("btn_doctrace", 1008, 442, 256, 28, "Issue traceability certificate")
e.bound("tx_action", 748, 548, 516, 214, "Form.actionMessage", 12, multiline="yes", wordwrap="normal")

# 6 Documents
f = pages[5]
f.list("lb_docs", 232, 76, 1032, 300, "Form.documents", "Form.document",
       [("docNo", "Number", 130), ("kind", "Kind", 230), ("version", "Version", 80), ("orderNo", "Order", 120), ("issuedAt", "Issued", 200), ("hash", "SHA-256", 272)])
f.rect("card_dinfo", 232, 392, 640, 340)
f.bound("tx_dinfo", 248, 406, 606, 310, "Form.docInfo", 12, multiline="yes", wordwrap="normal")
f.button("btn_pdf", 892, 392, 372, 28, "Export selected document to PDF")
f.bound("tx_pdfmsg", 892, 430, 372, 200, "Form.pdfMessage", 12, multiline="yes", wordwrap="normal")

# 7 Settings
g = pages[6]
g.text("mu_theme", 232, 76, 260, 18, "Appearance", 12)
g.drop("dd_theme", 232, 96, 240, "Form.ddTheme")
g.text("mu_landing", 232, 132, 260, 18, "Start page", 12)
g.drop("dd_landing", 232, 152, 240, "Form.ddLanding")
g.text("mu_currency", 232, 188, 260, 18, "Display currency for buyers", 12)
g.drop("dd_currency", 232, 208, 240, "Form.ddCurrency")
g.button("btn_savesettings", 232, 250, 180, 28, "Save preferences")
g.bound("tx_setmsg", 232, 286, 640, 36, "Form.settingsMessage", 12, multiline="yes", wordwrap="normal")
g.rect("card_about", 232, 340, 1032, 388)
g.bound("tx_about", 248, 356, 1000, 360, "Form.aboutText", 12, multiline="yes", wordwrap="normal")

# Shell: page 0 holds the chrome; pages 1..7 hold the seven views (page 1 = Overview).
shell_pages = [chrome] + pages
d_shell = FORMS / "Shell"
d_shell.mkdir(parents=True, exist_ok=True)
shell_form = {"$4d": {"version": "1", "kind": "form"}, "width": 1280, "height": 800, "windowTitle": "Provenance",
              "destination": "detailScreen", "windowSizingX": "fixed", "windowSizingY": "fixed",
              "rightMargin": 0, "bottomMargin": 0, "menuBar": "Menu Bar #1", "method": "method.4dm",
              "events": ["onLoad", "onUnload", "onClick", "onDoubleClick", "onSelectionChange", "onDataChange", "onCloseBox", "onTimer"],
              "pages": [{"objects": o} for o in shell_pages]}
(d_shell / "form.4DForm").write_text(json.dumps(shell_form, indent="\t", ensure_ascii=False) + "\n")
(d_shell / "method.4dm").write_text("Form.onFormEvent(FORM Event)\n")
print("forms written")
