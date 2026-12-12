# Reference notes — prototype game (observed 2026-12-13)

Screenshots in this folder were taken from the prototype game the GDD was modelled on.
Use them as a **UX/mechanics reference only**. Our game uses its own theme (cars), its own art, names and layout details. Don't copy art, characters or exact layouts.

## 1. Base layout (01–05)

| Element | What the prototype does | Status in our build |
| --- | --- | --- |
| Showcase wall | Big neon-framed wall, 2 brands per page (3x3 each). Top bar has 3 chips: `📕 203/954` collected, `หน้า 1/53` page, `¥ $/s` income. Large `<` `>` arrow tiles sit on the sides of the wall. Each card shows its own `$/s` under it | ✅ Have it. TODO: arrow tiles beside the wall, `$/s` chip style |
| Owner sign | Floating plaque above the wall: avatar + "คอลเลกชันของ <name>" | ✅ In the banner. TODO: separate floating plaque |
| Pedestals | 2 big standing cards on glowing round pedestals at the base front: "การ์ดที่ชื่นชอบ" (favorite) and "การ์ดที่ดีที่สุด" (best), with `$/s` billboards | ✅ Have it |
| Floor packs | A placed pack lies **flat on the floor as a large card tile**. Packs sit in a row beside the walkway. Each has a billboard countdown (`1h 18m 31s`) plus a progress bar | ⚠️ Ours stand upright on pads with a text timer. TODO: flat tiles + progress bar |
| Held pack | The selected hotbar pack is **held in the character's hand** (a Tool) and placed by clicking the floor | ⚠️ Ours places on the next free pad. TODO: Tool-based hold & place |
| Collect pad | A green pad near the walkway accumulates cash (`$3.14QN`, "รวบรวมทั้งหมด 10X") and shows "+XP". Players walk onto it to collect. A cyan pad sits next to it (open-all / upgrade) | ❌ Missing. Ours pays cash automatically. Consider a collect pad (more engagement) |
| Stations | "อัปเกรด" (upgrade) and "การประเมินระดับการ์ด" (card grading) consoles, and a "เปิดแพ็คทั้งหมด 🔵95" open-all station with a Robux price | ✅ Upgrade station. TODO: grading station, open-all station |
| Free reward | A "รางวัลฟรี" free-reward stand inside the base | ❌ Missing |

## 2. Conveyor (03, 05, 06)

- The lanes run in front of the bases, with white chevron arrows painted on the belt and yellow neon dotted edges.
- Packs ride **standing upright** as tall card boxes. Each pack has a 3-line billboard: a rarity/mutation word (e.g. ทองคำ, มรกต, เพชร, ความว่างเปล่า), the pack name, and the price in green.
- **Pack mutation tiers with multipliers** float above a gate on the lane: ทองคำ 3x, เอเมรัลด์ 5x, ว่างเปล่า 10x, เพชร 25x, เรนโบว์ 70x. Packs themselves roll a mutation tier.
  → Our conveyor packs are Standard only. TODO: roll a pack mutation when the pack spawns (multiplier applied to the card pulled).

## 3. HUD (01, 04)

- **Top**: 4 large warp buttons with icons: พลาซ่า (gold, podium), ฐาน (green, house, highlighted when active), ตลาด (purple, shop), เพิ่มเติม (grid icon).
- **Left**: 4 large square icon buttons (ร้านค้า, ความสำเร็จ, คลังไอเทม, ดัชนี) with **3D-style icon art** and the label under it. A red `!` badge sits on the Shop button.
- **Right**: a big "12X เงินสด" Robux card, three `¥ +62.9QN` / `+251.5QN` / `+1.3S` instant-cash buttons, then "เล่นอัตโนมัติ" / "ซื้ออัตโนมัติ" with Robux prices. A "รางวัลฟรี ถาวร!" gift icon sits above them.
- **Bottom-left**: huge green `¥ 32.29QN` cash. When cash is collected, a floating `+$523.88Q` pops above it and fades out.
- **Bottom-center**: 9 hotbar slots. Each slot has a pack icon, a mutation tag at the top (เพชร / ทองคำ / ความว่างเปล่า) and a count `x11`. The selected slot is highlighted gold. Under the slots: `แพ็กที่วางแล้ว: 4/33`.
- **Bottom-right**: weather/event timer (`00:20`), Event star, a friends boost `+0%`, a "ซ่อนบูสต์" toggle and the version `v87.0`.
  → Ours: same structure. TODO: icon art for the sidebar, instant-cash buttons, the `+cash` popup, mutation tag on hotbar slots, highlight the selected slot.

## 4. Market zone & window (07–10)

- The market is a **plaza of NPC stalls**: a centre "CARD MARKET" counter with NPC shopkeepers, plus stalls on the left and right (Exchange, Pet…, etc.).
- The window **opens automatically when you walk up to the counter** (no button press) and closes when you walk away.
- Window layout: playing-card art header, title tab "ตลาดการ์ด", red `X`, "รีเฟรชสต็อค: 01:38" timer, then a vertical scrolling list. Each row has:
  - the pack icon, with its mutation tag (ทองคำ) under it
  - the name, and `สต็อก: x4`
  - a yellow "โอกาสสุ่ม" (odds) button
  - a green cash price and a purple Robux price, with a red `-40%` corner tag
- Footer: "เติมสต็อก" (restock, Robux), "ซื้อทั้งหมด" (buy all), "ซื้ออัตโนมัติ" (auto-buy, Robux).
- The odds open as a **side panel** to the left of the window: a 3x3 grid of the pack's cards with a % above each.
  → Ours is a 2x3 grid with odds in a separate window. TODO: vertical row list, side odds panel with card art, auto-open on proximity.

## 5. Plaza (11)

- An open square. At the back are 5 alcoves/doors, with leaderboard boards and **statues of the top players on pedestals** (avatar dummies with name tags), and a crown icon over the centre door.
- Decorative set piece (a large dragon statue) and light beams.
  → Ours has 2 boards. TODO: top-3 player statues (HumanoidDescription from UserId), themed set piece.

## 6. Index window (12)

- On the left are category tabs per pack with an icon each, plus "รายการโปรด" (favorites) and an event toggle.
- Header: `181/954` total and `9/9` for the selected pack.
- A 3-column grid of large cards. Each card has an eye "ตรวจสอบ" (inspect) icon and a mutation tag (เรนโบว์). Owned mutation variants show as frame colours.
- Footer: "รับทั้งหมด" (claim all) and the rule text: **collecting all 9 cards of a pack permanently reduces that pack's hatch time by 30%**.
  → Our set bonus is a cash multiplier. Consider adding the -30% hatch time per completed brand, and a claim-all reward.

## Not captured yet

- The pack-opening reveal animation, Achievements, Inventory, Shop and Upgrade windows, and the "เพิ่มเติม" menu.
  To capture: open a pack and these menus while recording, then add the screenshots here.
