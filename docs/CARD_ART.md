# รูปการ์ดและซอง (2D art จาก AI)

การ์ดและซองเป็นของแบน ใช้รูปจาก AI มาซ้อนกัน ไม่ต้องปั้น 3D
ระบบพร้อมแล้ว: รูปไหนยังไม่มี เกมจะใช้หน้าตาแบบเดิมแทน ใส่ทีละรูปได้

## ชั้นของการ์ด

| ชั้น | อะไร | จำนวนรูป | ขนาด | ช่องใน `src/shared/ArtIds.luau` |
|---|---|---|---|---|
| 1 | พื้นหลัง (ฉาก) ตาม rarity | 6 | 1024 × 1422 ไม่โปร่งใส | `Background.<Rarity>` |
| 1* | พื้นหลังการ์ดกลายพันธุ์ (แทนชั้น 1) | 3 | 1024 × 1422 ไม่โปร่งใส | `MutationBackground.Gold/Diamond/Void` |
| 2 | รูปรถ | 90 | 1024 × 1024 **พื้นหลังโปร่งใส** | `Car.<Brand>_<1-9>` |
| 3 | เอฟเฟกต์เงา/โฮโลแกรม | – | – | เกมทำเอง ไม่ต้องใช้รูป |
| 4 | กรอบตาม rarity | 6 | 1024 × 1422 **ตรงกลางโปร่งใส** | `Frame.<Rarity>` |
| 5 | ป้ายและตัวหนังสือ | – | – | เกมเขียนเอง (ชื่อ, $/s, Speed, Lv, rarity) เพราะตัวเลขเปลี่ยนตามเลเวลและเกรด |

สัดส่วนการ์ดคือ **กว้าง : สูง = 0.72 : 1** (1024 × 1422)

### ตำแหน่งที่ต้องเว้นไว้ในกรอบ (ชั้น 4)

ตัวหนังสือที่เกมเขียนเองอยู่ตรงนี้ (สัดส่วนจากความสูงการ์ด) กรอบควรมีแผ่นรองเข้มๆ ตรงนี้เพื่อให้อ่านง่าย:

- บนสุด 3–10%: เลข `#08/09` ซ้าย, ชื่อ rarity ขวา
- 11–17%: ชื่อยี่ห้อ
- 20–62%: หน้าต่างโปร่งใสให้เห็นรถ (ชั้น 2) — รถจะถูกวางกลางช่องนี้
- 62–72%: ชื่อรุ่นรถ
- 72–95%: $/s, Speed, Lv, หลอด EXP

## ซอง

ซองเป็นแผ่นแบน สีตามยี่ห้อ มีโลโก้ยี่ห้อพิมพ์ทั้งสองด้าน ใช้ทั้งบนสายพาน ตอนถือ และในหน้าต่างต่างๆ
ซอง Gold / Diamond ใช้โลโก้เดียวกัน แต่สีซองและขอบเปลี่ยนเอง

| อะไร | จำนวนรูป | ขนาด | ช่อง |
|---|---|---|---|
| โลโก้ยี่ห้อ (แบน เรียบ ไม่ใช่การ์ตูนตัวละคร) | 10 | 1024 × 1024 **พื้นหลังโปร่งใส** | `BrandLogo.<Brand>` |

## วิธีเอาเข้าเกม

1. Gen รูปแล้วเซฟเป็น PNG ใส่โฟลเดอร์ `assets/images/` ตามชื่อไฟล์ด้านล่าง
2. บอกผม ผมจะอัปโหลดเป็น Image ขึ้นบัญชี Roblox ของเกม แล้วใส่ ID ลง `ArtIds.luau` ให้
   (หรือจะอัปโหลดเองใน Studio → Asset Manager แล้วก๊อป ID มาใส่ก็ได้ รูปแบบ `"rbxassetid://123456"`)
3. รูปต้องผ่านการตรวจของ Roblox ก่อนจะขึ้นในเกม

ชื่อไฟล์:

- พื้นหลัง: `bg_Common.png` … `bg_Mythic.png`, กลายพันธุ์ `bg_Gold.png`, `bg_Diamond.png`, `bg_Void.png`
- กรอบ: `frame_Common.png` … `frame_Mythic.png`
- โลโก้: `logo_Rustline.png` … `logo_Titan.png`
- รถ: `car_<Brand>_<เลข 1-9>.png` ตามตารางด้านล่าง

## คำแนะนำตอน gen

- **ห้ามเหมือนรถหรือโลโก้ยี่ห้อจริง** ทุกยี่ห้อในเกมเป็นชื่อสมมติ
- รถทุกคันมุมเดียวกัน (3/4 ด้านหน้า) แสงคล้ายกัน ขนาดในภาพใกล้กัน จะดูเป็นชุดเดียวกัน
- รถในยี่ห้อเดียวกันใช้สไตล์และสีตามสียี่ห้อ ให้คนดูแล้วรู้ว่ายี่ห้อไหน
- รถยิ่ง rarity สูงยิ่งดูแพง/ล้ำ (Common = รถบ้าน, Mythic = ไฮเปอร์คาร์คอนเซ็ปต์)
- พื้นหลังไม่ต้องมีรถ และไม่ต้องมีตัวหนังสือ
- กรอบไม่ต้องมีตัวหนังสือหรือตัวเลข (เกมเขียนเอง)
- ทุกรูปต้องผ่านกฎ Roblox (ไม่มีโลโก้จริง ไม่มีคนจริง ไม่มีข้อความแปลกๆ)

| Rarity | พื้นหลัง (แนะนำ) | กรอบ (แนะนำ) |
|---|---|---|
| Common | โรงรถปูนธรรมดา | เหล็กเทา |
| Uncommon | ลานซ้อมสีเขียว | ทองแดงเขียว |
| Rare | สนามกลางคืนไฟน้ำเงิน | เงินฟ้า |
| Epic | อุโมงค์นีออนม่วง | ม่วงเรืองแสง |
| Legendary | pit garage ไฮเทคแสงทอง | ทองสลัก |
| Mythic | มิติโฮโลแกรมสีรุ้ง | คริสตัลสีรุ้ง |

## รายชื่อรถทั้งหมด (90 คัน)

### Rustline (สียี่ห้อ RGB 190, 120, 70)

| ไฟล์ | รุ่น | Rarity |
|---|---|---|
| `car_Rustline_1.png` | Pebble | Common |
| `car_Rustline_2.png` | Mule | Common |
| `car_Rustline_3.png` | Scout | Uncommon |
| `car_Rustline_4.png` | Ranger | Uncommon |
| `car_Rustline_5.png` | Dustrunner | Rare |
| `car_Rustline_6.png` | Canyon | Rare |
| `car_Rustline_7.png` | Ironjaw | Epic |
| `car_Rustline_8.png` | Sandstorm | Legendary |
| `car_Rustline_9.png` | Old Faithful | Mythic |

### Kitsune (สียี่ห้อ RGB 255, 120, 60)

| ไฟล์ | รุ่น | Rarity |
|---|---|---|
| `car_Kitsune_1.png` | Kit | Common |
| `car_Kitsune_2.png` | Ember | Common |
| `car_Kitsune_3.png` | Drift-R | Uncommon |
| `car_Kitsune_4.png` | Sakura GT | Uncommon |
| `car_Kitsune_5.png` | Kaze | Rare |
| `car_Kitsune_6.png` | Ronin | Rare |
| `car_Kitsune_7.png` | Onibi | Epic |
| `car_Kitsune_8.png` | Shogun RS | Legendary |
| `car_Kitsune_9.png` | Nine-Tail | Mythic |

### Nordvik (สียี่ห้อ RGB 120, 170, 220)

| ไฟล์ | รุ่น | Rarity |
|---|---|---|
| `car_Nordvik_1.png` | Fjord | Common |
| `car_Nordvik_2.png` | Tundra | Common |
| `car_Nordvik_3.png` | Frost | Uncommon |
| `car_Nordvik_4.png` | Glacier | Uncommon |
| `car_Nordvik_5.png` | Aurora | Rare |
| `car_Nordvik_6.png` | Valkyr | Rare |
| `car_Nordvik_7.png` | Mjolnir | Epic |
| `car_Nordvik_8.png` | Ragnar | Legendary |
| `car_Nordvik_9.png` | Polaris X | Mythic |

### Velocita (สียี่ห้อ RGB 230, 40, 50)

| ไฟล์ | รุ่น | Rarity |
|---|---|---|
| `car_Velocita_1.png` | Piccola | Common |
| `car_Velocita_2.png` | Strada | Common |
| `car_Velocita_3.png` | Corsa | Uncommon |
| `car_Velocita_4.png` | Veloce | Uncommon |
| `car_Velocita_5.png` | Furia | Rare |
| `car_Velocita_6.png` | Tempesta | Rare |
| `car_Velocita_7.png` | Fulmine | Epic |
| `car_Velocita_8.png` | Leggenda | Legendary |
| `car_Velocita_9.png` | Assoluta | Mythic |

### Ironclad (สียี่ห้อ RGB 110, 115, 125)

| ไฟล์ | รุ่น | Rarity |
|---|---|---|
| `car_Ironclad_1.png` | Brick | Common |
| `car_Ironclad_2.png` | Hauler | Common |
| `car_Ironclad_3.png` | Bulwark | Uncommon |
| `car_Ironclad_4.png` | Rampart | Uncommon |
| `car_Ironclad_5.png` | Juggernaut | Rare |
| `car_Ironclad_6.png` | Titanfist | Rare |
| `car_Ironclad_7.png` | Warden | Epic |
| `car_Ironclad_8.png` | Colossus | Legendary |
| `car_Ironclad_9.png` | Fortress Z | Mythic |

### Solaris (สียี่ห้อ RGB 255, 200, 60)

| ไฟล์ | รุ่น | Rarity |
|---|---|---|
| `car_Solaris_1.png` | Ray | Common |
| `car_Solaris_2.png` | Flare | Common |
| `car_Solaris_3.png` | Corona | Uncommon |
| `car_Solaris_4.png` | Helio | Uncommon |
| `car_Solaris_5.png` | Zenith | Rare |
| `car_Solaris_6.png` | Solstice | Rare |
| `car_Solaris_7.png` | Eclipse | Epic |
| `car_Solaris_8.png` | Supernova | Legendary |
| `car_Solaris_9.png` | Sunforge | Mythic |

### Zephyr (สียี่ห้อ RGB 90, 230, 200)

| ไฟล์ | รุ่น | Rarity |
|---|---|---|
| `car_Zephyr_1.png` | Breeze | Common |
| `car_Zephyr_2.png` | Gust | Common |
| `car_Zephyr_3.png` | Current | Uncommon |
| `car_Zephyr_4.png` | Cyclone | Uncommon |
| `car_Zephyr_5.png` | Jetstream | Rare |
| `car_Zephyr_6.png` | Monsoon | Rare |
| `car_Zephyr_7.png` | Typhoon | Epic |
| `car_Zephyr_8.png` | Hurricane | Legendary |
| `car_Zephyr_9.png` | Skyborn | Mythic |

### Monarch (สียี่ห้อ RGB 150, 90, 220)

| ไฟล์ | รุ่น | Rarity |
|---|---|---|
| `car_Monarch_1.png` | Page | Common |
| `car_Monarch_2.png` | Squire | Common |
| `car_Monarch_3.png` | Baron | Uncommon |
| `car_Monarch_4.png` | Duke | Uncommon |
| `car_Monarch_5.png` | Regent | Rare |
| `car_Monarch_6.png` | Sovereign | Rare |
| `car_Monarch_7.png` | Emperor | Epic |
| `car_Monarch_8.png` | Crown GT | Legendary |
| `car_Monarch_9.png` | Dynasty | Mythic |

### Thunderbolt (สียี่ห้อ RGB 255, 240, 80)

| ไฟล์ | รุ่น | Rarity |
|---|---|---|
| `car_Thunderbolt_1.png` | Spark | Common |
| `car_Thunderbolt_2.png` | Static | Common |
| `car_Thunderbolt_3.png` | Volt | Uncommon |
| `car_Thunderbolt_4.png` | Surge | Uncommon |
| `car_Thunderbolt_5.png` | Arc | Rare |
| `car_Thunderbolt_6.png` | Tesla-9 | Rare |
| `car_Thunderbolt_7.png` | Overload | Epic |
| `car_Thunderbolt_8.png` | Stormcaller | Legendary |
| `car_Thunderbolt_9.png` | Zeus Prime | Mythic |

### Titan (สียี่ห้อ RGB 60, 220, 120)

| ไฟล์ | รุ่น | Rarity |
|---|---|---|
| `car_Titan_1.png` | Atlas | Common |
| `car_Titan_2.png` | Kronos | Common |
| `car_Titan_3.png` | Hyperion | Uncommon |
| `car_Titan_4.png` | Oceanus | Uncommon |
| `car_Titan_5.png` | Rhea | Rare |
| `car_Titan_6.png` | Theia | Rare |
| `car_Titan_7.png` | Prometheus | Epic |
| `car_Titan_8.png` | Olympus | Legendary |
| `car_Titan_9.png` | Genesis | Mythic |
