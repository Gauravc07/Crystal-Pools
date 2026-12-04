-- ============================================================================
-- CAC · Equipment (Minder list × 2) and consultancy (custom price) quotations
--
-- Equipment: items from the Minder India price list 2026-2027 (discounted price). The selling price
-- is 2 × the Minder price. Quotation is short, like an invoice. Items without a code or priced on
-- request in the list are not included.
-- Consultancy: two formats, end user and architect. The price is entered for each quotation.
-- Quotations: EQ/<initials>/<yy>/<Mon>/<nn>-V<n> and CON/<initials>/<yy>/<Mon>/<nn>-V<n>.
-- ============================================================================

alter table cac.frp_requirement drop constraint frp_requirement_type_check;
alter table cac.frp_requirement add constraint frp_requirement_type_check
  check (type in ('frp_pool','jacuzzi_system','styling','waterproofing','equipment','consultancy'));

-- The Minder price list (discounted price, before GST)
create table cac.minder_item (
  code text primary key,
  description text not null,
  unit text not null default 'each',
  minder_price numeric(12,2) not null check (minder_price >= 0),
  sort int not null
);
alter table cac.minder_item enable row level security;
revoke all on cac.minder_item from anon, authenticated;
grant select on cac.minder_item to authenticated;
grant all on cac.minder_item to service_role;
create policy "staff read" on cac.minder_item for select to authenticated using (cac.is_staff());

insert into cac.minder_item (code, sort, description, unit, minder_price) values
  ('PL-FL-PIPELESS-FILTER', 1, 'Wall mount pipeless filter, FRP shell, 15 m³/h, 1.5 HP × 1 pump, 220V/50Hz', 'each', 60000),
  ('PL-FL-PIPELESS-HANDRAIL', 2, 'Optional: SS hand rail for the pipeless filter', 'each', 3000),
  ('PL-FL-PIPELESS-TIMER', 3, 'Optional: auto timer controller for the pipeless filter', 'each', 9000),
  ('PL-FL-450MM-TM', 4, 'Top mount sand filter, dia 450 mm, 1.5" multiport valve (M18)', 'each', 11500),
  ('PL-FL-550MM-TM', 5, 'Top mount sand filter, dia 525 mm, 1.5" multiport valve (M21)', 'each', 12900),
  ('PL-FL-650MM-TM', 6, 'Top mount sand filter, dia 625 mm, 1.5" multiport valve (M25)', 'each', 14500),
  ('PL-FL-700MM-TM', 7, 'Top mount sand filter, dia 700 mm, 1.5" multiport valve (M28)', 'each', 17500),
  ('PL-FL-760MM-TM', 8, 'Top mount sand filter, dia 760 mm, 2.0" multiport valve (M30)', 'each', 21000),
  ('PL-FL-860MM-TM', 9, 'Top mount sand filter, dia 860 mm, 2.0" multiport valve (M34)', 'each', 23600),
  ('PL-FL-960MM-TM', 10, 'Top mount sand filter, dia 960 mm, 2.0" multiport valve (M36)', 'each', 25500),
  ('PL-FL-1000MM-TM', 11, 'Top mount sand filter, dia 1000 mm, 2.0" multiport valve (M40)', 'each', 34000),
  ('PL-FL-1200MM-TM', 12, 'Top mount sand filter, dia 1200 mm, 2.0" multiport valve (M46)', 'each', 45000),
  ('PL-FL-900MM-SM', 13, 'Side mount sand filter, dia 960 mm, 2.0" multiport valve (MS36)', 'each', 28000),
  ('PL-FL-1000MM-SM', 14, 'Side mount sand filter, dia 1000 mm, 2.0" multiport valve (MS40)', 'each', 37000),
  ('PL-FL-1200MM-SM', 15, 'Side mount sand filter, dia 1200 mm, 2.0" multiport valve (MS46)', 'each', 44000),
  ('PL-1.5-MPV-CLIP', 16, 'Top mount 6-way multiport valve, 1.5", clamp style (clip fit)', 'each', 5000),
  ('PL-1.5-MPV-TM', 17, 'Top mount 6-way multiport valve, 1.5", flange style (nutbolt fit)', 'each', 5500),
  ('PL-2-MPV-TM', 18, 'Top mount 6-way multiport valve, 2.0", flange style (nutbolt fit)', 'each', 7500),
  ('PL-1.5-MPV-SM', 19, 'Side mount 6-way multiport valve, 1.5" (bend)', 'each', 5500),
  ('PL-2-MPV-SM', 20, 'Side mount 6-way multiport valve, 2.0" (bend)', 'each', 8850),
  ('JAC-WCP-750E-1HP', 21, 'Bathtub-spa filter pump, 1.0 HP, 220V/50Hz', 'each', 8800),
  ('JAC-WCP-1100E-1.5HP', 22, 'Bathtub-spa filter pump, 1.5 HP, 220V/50Hz', 'each', 11000),
  ('JAC-WCP1500-E-2HP', 23, 'Bathtub-spa filter pump, 2.0 HP, 220V/50Hz', 'each', 12500),
  ('PU-SUPB100', 24, 'Pool circulation pump, 1 HP, 220V/50Hz', 'each', 12460),
  ('PU-SUPB150', 25, 'Pool circulation pump, 1.5 HP, 220V/50Hz', 'each', 13650),
  ('PU-SUPB200', 26, 'Pool circulation pump, 2.0 HP, 220V/50Hz', 'each', 14350),
  ('PU-SUPB300', 27, 'Pool circulation pump, 3.0 HP, 220V/50Hz', 'each', 16380),
  ('SP-PU-Basket-1.5', 28, 'PP basket strainer, 1.5" flange end', 'each', 6250),
  ('SP-PU-Basket-2', 29, 'PP basket strainer, 2" flange end', 'each', 7250),
  ('SP-PU-Basket-4', 30, 'PP basket strainer, 4" flange end', 'each', 11000),
  ('JAC-Blower', 31, 'Pool air blower, 900 W, 220-240V/50Hz', 'each', 6200),
  ('ACC-CouCurrentJet-3', 32, 'Swim jet counter current, 3.0 HP × 1 pump, 220V/50Hz', 'each', 88550),
  ('ACC-CouCurrentJet-4', 33, 'Swim jet counter current, 4.0 HP × 1 pump, 220V/50Hz', 'each', 95000),
  ('ACC-CouCurrentJet-5', 34, 'Swim jet counter current, 5.5 HP × 1 pump, 380V/50Hz', 'each', 125000),
  ('ACC-Robot-W', 35, 'Automatic robot pool cleaner, coverage 100 sq m', 'each', 45000),
  ('ACC-Robot-S', 36, 'Automatic robot pool cleaner, coverage 200 sq m', 'each', 67000),
  ('ACC-Curtain-1', 37, 'Water descent, 300 mm with LED', 'each', 5500),
  ('ACC-Curtain-2', 38, 'Water descent, 600 mm with LED', 'each', 7500),
  ('ACC-Curtain-3', 39, 'Water descent, 900 mm with LED', 'each', 10500),
  ('ACC-Curtain-4', 40, 'Water descent, 1200 mm with LED', 'each', 11750),
  ('HUWL-6001-21', 41, 'Pool underwater light, SS 304, warm / cool white / RGB LED, 12W & 18W, 12V DC, IP68', 'each', 2500),
  ('LIGHT-FSS', 42, 'Pool underwater light, SS 304, warm / cool white / RGB LED, 3W & 9W, 12V DC, IP68', 'each', 1750),
  ('LIGHT-FSS-9', 43, 'Pool underwater light, SS 304, warm / cool white / RGB LED, 24W & 18W, 12V DC, IP68', 'each', 2200),
  ('LIGHT-FSS-6', 44, 'Pool underwater light, heavy SS 304, warm / cool white / RGB LED, 24W, 12V DC, IP68', 'each', 2500),
  ('LIGHT-FSSR', 45, 'Fountain underwater ring light, SS 304, warm / cool white / RGB LED, 3W, 12V DC, IP68', 'each', 3000),
  ('LIGHT-SS-Conceal', 46, 'Pool underwater conceal light, SS 304, warm / cool white / RGB LED, 12W & 18W, 12V DC, IP68', 'each', 3000),
  ('LIGHT-FSS-Stand', 47, 'Fountain underwater stand light, SS 304, warm / cool white / RGB LED, 3W, 12V DC, IP68', 'each', 1500),
  ('LIGHT-ABS-9', 48, 'Pool underwater light, ABS, warm / cool white / RGB LED, 24W, 12V DC, IP68', 'each', 1800),
  ('LIGHT-ABS-6', 49, 'Pool underwater light, 6" dia ABS, warm / cool white / RGB LED, 24W, 12V DC, IP68', 'each', 1800),
  ('LIGHT-ABS-4', 50, 'Pool underwater light, 4" dia ABS, warm / cool white / RGB LED, 24W, 12V DC, IP68', 'each', 1500),
  ('ACC-2-STEP-OVFLOW', 51, 'Overflow-type pool ladder, SS 304, 2-step, dia 42 mm, 1.0 mm', 'each', 7250),
  ('ACC-3-STEP-OVFLOW', 52, 'Overflow-type pool ladder, SS 304, 3-step, dia 42 mm, 1.0 mm', 'each', 8100),
  ('ACC-4-STEP-OVFLOW', 53, 'Overflow-type pool ladder, SS 304, 4-step, dia 42 mm, 1.0 mm', 'each', 9000),
  ('ACC-5-STEP-OVFLOW', 54, 'Overflow-type pool ladder, SS 304, 5-step, dia 42 mm, 1.0 mm', 'each', 11500),
  ('ACC-2-STEP-R', 55, 'Camel-type pool ladder, SS 304, 2-step, dia 42 mm, 1.0 mm', 'each', 5650),
  ('ACC-3-STEP-R', 56, 'Camel-type pool ladder, SS 304, 3-step, dia 42 mm, 1.0 mm', 'each', 5950),
  ('ACC-4-STEP-R', 57, 'Camel-type pool ladder, SS 304, 4-step, dia 42 mm, 1.0 mm', 'each', 6250),
  ('ACC-5-STEP-R', 58, 'Camel-type pool ladder, SS 304, 5-step, dia 42 mm, 1.0 mm', 'each', 6950),
  ('HP-ST-SS', 59, 'Blue FRP pool suction trolley platform, 460 × 300 mm', 'each', 9000),
  ('ACC-GRA-6"White(N)', 60, 'Overflow grating 180 mm (6") single pin, 25 mm', 'per meter', 540),
  ('ACC-GRA-8"White(N)', 61, 'Overflow grating 200 mm (8") single pin, 25 mm', 'per meter', 560),
  ('ACC-GRA-10"White(N)', 62, 'Overflow grating 250 mm (10") single pin, 25 mm', 'per meter', 580),
  ('ACC-GRA-12"White(N)', 63, 'Overflow grating 300 mm (12") single pin, 25 mm', 'per meter', 625),
  ('ACC-GRA-10"White(O)', 64, 'Overflow grating 250 mm (10") single pin, 30 mm', 'per meter', 625),
  ('ACC-GRA-12"White(O)', 65, 'Overflow grating 300 mm (12") single pin, 30 mm', 'per meter', 680),
  ('ACC-GRA-10"White(O)D', 66, 'Overflow grating 250 mm (10") double pin, 35 mm', 'per meter', 600),
  ('ACC-GRA-12"White(O)D', 67, 'Overflow grating 300 mm (12") double pin, 35 mm', 'per meter', 650),
  ('ACC-GRA-14"White(O)T', 68, 'Overflow grating 350 mm (14") three pin, 35 mm', 'per meter', 950),
  ('ACC-GRA-16"White(O)T', 69, 'Overflow grating 400 mm (16") three pin, 35 mm', 'per meter', 1000),
  ('ACC-GRA-18"White(O)T', 70, 'Overflow grating 450 mm (18") three pin, 35 mm', 'per meter', 1200),
  ('ACC-GRA-20"White(O)T', 71, 'Overflow grating 500 mm (20") three pin, 35 mm', 'per meter', 1500),
  ('ACC-R-Drain Cover', 72, 'Round anti-suction main drain cover and frame (ABS), dia 193 mm, max flow 33.5 m³/h', 'each', 550),
  ('ACC-S-Drain Cover', 73, 'Square main drain cover and frame (ABS), 300 × 300 mm, max flow 88 m³/h', 'each', 1600),
  ('RCC-1.5'' Wall-I', 74, 'Adjustable floor inlet nozzle 1.5", push fit, ABS, for 2" UPVC / PVC pipe', 'each', 350),
  ('RCC-2'' Return-I', 75, 'Adjustable floor inlet nozzle 2", push fit, ABS, for 2" UPVC / PVC pipe', 'each', 350),
  ('RCC-2" Wall-I', 76, 'Eyeball wall inlet nozzle 2", push fit, ABS, for 2" UPVC / PVC pipe', 'each', 350),
  ('RCC-2'' Suction-I', 77, 'Vacuum suction nozzle 2", push fit, ABS, for 2" UPVC / PVC pipe', 'each', 350),
  ('JAC-MASSAGE NOZZLE', 78, 'Spa massage jacuzzi nozzle 1.5", push fit, ABS, for 1.5" PVC pipe', 'each', 1250),
  ('PLMB-Cvalve', 79, 'Safety check valve, size 2"', 'each', 875),
  ('ELEC-Junc-Box', 80, 'Light junction box for LED light cable connection', 'each', 470),
  ('JAC-Air Cont', 81, 'Jacuzzi air controller', 'each', 1050),
  ('ACC-STANDARD-WALL', 82, 'Standard skimmer, ABS, white, 1.5" threaded', 'each', 2000),
  ('ACC-WIDEM-SKIMMER', 83, 'Wide mouth skimmer, ABS, white, 1.5" threaded', 'each', 6000),
  ('CLEQ-Hose-9', 84, 'PE vacuum hose, 1.5" (38 mm), 30'' (9 m)', 'each', 1250),
  ('CLEQ-Hose-11', 85, 'PE vacuum hose, 1.5" (38 mm), 36'' (11 m)', 'each', 1710),
  ('CLEQ-Hose-15', 86, 'PE vacuum hose, 1.5" (38 mm), 50'' (15 m)', 'each', 2100),
  ('CLEQ-Hose-30', 87, 'PE vacuum hose, 1.5" (38 mm), 100'' (30 m)', 'each', 3900),
  ('CLEQ-Hose-EVA-9', 88, 'EVA spiral vacuum hose, 1.5" (38 mm), 30'' (9 m)', 'each', 1500),
  ('CLEQ-Hose-EVA-11', 89, 'EVA spiral vacuum hose, 1.5" (38 mm), 36'' (11 m)', 'each', 2100),
  ('CLEQ-Hose-EVA-15', 90, 'EVA spiral vacuum hose, 1.5" (38 mm), 50'' (15 m)', 'each', 2500),
  ('CLEQ-Hose-EVA-30', 91, 'EVA spiral vacuum hose, 1.5" (38 mm), 100'' (30 m)', 'each', 4500),
  ('ACC-SS VacumH -18', 92, 'SS vacuum head, 18", connection 1.5" (38 mm)', 'each', 11000),
  ('ACC-SS VacumH -24', 93, 'SS vacuum head, 24", connection 1.5" (38 mm)', 'each', 13000),
  ('ACC-SS VacumH -36', 94, 'SS vacuum head, 36", connection 1.5" (38 mm)', 'each', 18000),
  ('CLEQ-ALSucHead-14', 95, 'Aluminium vacuum head, 13.5", connection 1.5" (38 mm)', 'each', 1500),
  ('CLEQ-ALSucHead-18', 96, 'Aluminium vacuum head, 17.5", connection 1.5" (38 mm)', 'each', 1900),
  ('CLEQ-SuctionW.W.S.B', 97, 'Flexible vacuum head with swivel and side brush, 14", connection 1.5" (38 mm)', 'each', 1280),
  ('CLEQ-Pool Brush-18', 98, 'Standard curved wall brush, nylon bristle, 18" / 46 cm', 'each', 350),
  ('CLEQ-Alu-BWbrush-18', 99, 'Deluxe curved wall brush with alu back, nylon bristle, 18" / 46 cm', 'each', 875),
  ('CLEQ-Algae Brush-10', 100, 'Algae brush, SS bristle, 10" / 26 cm', 'each', 550),
  ('CLEQ-M AlageBrush-18', 101, 'Deluxe curved algae brush with alu back, nylon bristle, 18" / 46 cm', 'each', 950),
  ('CLEQ-Deep net (Blue)', 102, 'Heavy duty plastic leaf rake, long wear screen mesh, blue net', 'each', 570),
  ('CLEQ-Deep net (White)', 103, 'Heavy duty plastic leaf rake, long wear screen mesh, white net', 'each', 570),
  ('CLEQ-Pole-8ft', 104, 'Telescopic ribbed pole, aluminium, 2 × 240 cm, silver/blue', 'each', 1480),
  ('CLEQ-TelPole-(S)', 105, 'Telescopic ribbed pole, aluminium, 2 × 120 cm, silver/blue', 'each', 950),
  ('CLEQ-Pole-7.2', 106, 'Telescopic ribbed pole, aluminium, 7.2 m, 3 × 240 cm, silver/blue', 'each', 2650),
  ('CLEQ-Test kit', 107, 'Swimming pool water test kit, basic pH and chlorine', 'each', 270),
  ('CLEQ-Test kit refill', 108, 'Pool test kit refill set, pH and chlorine', 'each', 150),
  ('ACC-AM-CHLORINEBROMINE', 109, 'Automatic chemical feeder with mounting base, for 3-inch chlorine tablets, 1 1/2" pipe', 'each', 3000),
  ('CLEQ-Dispenser-7', 110, 'Chemical floating dispenser for 3" chlorine tablet', 'each', 950),
  ('HP-FRP-MU-1200', 111, 'FRP mushroom umbrella, 1200 × 2400 mm', 'each', 18000),
  ('HP-FRP-MU-1800', 112, 'FRP mushroom umbrella, 1800 × 2400 mm', 'each', 22000),
  ('FRP-Lounger', 113, 'FRP deck lounger', 'each', 8000),
  ('FRP-Lounger-N', 114, 'FRP deck lounger', 'each', 8000),
  ('FRP-Sea-Horse', 115, 'Sea horse, FRP, height 4 ft', 'each', 8000),
  ('FRP-F5-SingaporeLion', 116, 'Singapore lion, FRP, height 4 ft', 'each', 14000),
  ('FRP-Dolphin-2FT', 117, 'Dolphin, FRP, height 2 ft', 'each', 4000),
  ('FRP-Dolphin-3FT', 118, 'Dolphin, FRP, height 3 ft', 'each', 7000),
  ('FRP-Dolphin-4FT', 119, 'Dolphin, FRP, height 4 ft', 'each', 14000),
  ('ACC-STARTING-BLOCK-1', 120, 'One step starting block, 500 × 450 mm, SS 304 and fibre glass', 'each', 9500),
  ('ACC-STARTING-BLOCK-2', 121, 'Two step starting block, 500 × 600 mm, SS 304 and fibre glass', 'each', 15500),
  ('ACC-LIFE-BUOY-RING', 122, 'Lifebuoy for adult, 28", polyethylene, 2.5 kg', 'each', 2400),
  ('ACC-LIFE-BUOY-RING-W', 123, 'Lifebuoy for child, 21", polyethylene, 1.2 kg', 'each', 1500),
  ('ACC-Life Jac-450GM', 124, 'Life jacket for adult and child, orange, up to 90 kg, 450 g, CE and ISO', 'each', 950),
  ('ACC-Life Jac-525GM', 125, 'Life jacket for adult and child, orange, up to 90 kg, 525 g, CE and ISO', 'each', 1490),
  ('ACC-LIFE-SEVING', 126, 'Life saving hook, 80 cm, aluminium', 'each', 1500),
  ('SP-FIL-Pipeless-Bag-12', 127, 'Filter bag 8.5" dia, 12" length, for 15 m³/h', 'each', 1150),
  ('SP-FIL-Pipeless-Bag-16', 128, 'Filter bag 8.5" dia, 16" length, for 15 m³/h', 'each', 1300),
  ('SP-FIL-Pipeless-Bag-20', 129, 'Filter bag 8.5" dia, 20" length, for 25 m³/h', 'each', 2100),
  ('SP-FIL-Disc-Tran', 130, 'Vacuum disc, transparent', 'each', 1700),
  ('SP-FIL-Disc-Plain', 131, 'Vacuum disc, plain', 'each', 1500),
  ('SP-FIL-Ring-Big', 132, 'Pipeless ring bag filter ring, big', 'each', 1700),
  ('SP-FIL-Ring-Small', 133, 'Pipeless ring bag filter ring, small', 'each', 1500),
  ('SP-Fil-Basket', 134, 'Filter basket', 'each', 2400),
  ('FRP-LOTIC-JET', 135, 'Jet nozzle for wall mount filter, 1.5", push fit, ABS', 'each', 1450),
  ('SP-FIL-Controler B', 136, 'Control box for pump control and underwater light, differential protection, IP-65, 220/240V, 16A', 'each', 6500),
  ('SP-FIL-Knock-1', 137, 'Sand filter drain plug assembly 1"', 'each', 1500),
  ('SP-FIL-Knock-1.5', 138, 'Sand filter drain plug assembly 1.5"', 'each', 1250),
  ('SP-FIL-Hub-1.5', 139, 'Sand filter distribution hub 1.5", for 450–700 T', 'each', 950),
  ('SP-FIL-Hub-2.0', 140, 'Sand filter distribution hub 2.0", for 800–1200 T', 'each', 1100),
  ('SP-FIL-lateral-450-700', 141, 'Sand filter distribution lateral, for 450–700 T', 'each', 425),
  ('SP-FIL-lateral-800-1000', 142, 'Sand filter distribution lateral, for 800–1000 T', 'each', 550),
  ('SP-FIL-lateral-1200', 143, 'Sand filter distribution lateral, for 1200 T', 'each', 1560),
  ('SP-MPV-Rotors-1.5', 144, 'Multiport valve diverter, 1.5"', 'each', 900),
  ('SP-MPV-Rotors-2.0', 145, 'Multiport valve diverter, 2.0"', 'each', 990),
  ('SP-FIL-Gasket-1.5', 146, 'Multiport valve diverter gasket, 1.5"', 'each', 350),
  ('SP-FIL-Gasket-2', 147, 'Multiport valve diverter gasket, 2.0"', 'each', 550),
  ('SP-Mpv-Drain Plug', 148, 'Multiport valve drain plug', 'each', 450),
  ('SP-Mpv-Clamp', 149, 'Multiport valve clamp, 1.5"', 'each', 2000),
  ('SP-FIL-Fil Ring', 150, 'Multiport valve O-ring, 1.5"', 'each', 250),
  ('SP-Mpv-Handle', 151, 'Multiport valve handle, for 450–1200 T', 'each', 1500),
  ('SP-MPV-Ring-1.5', 152, 'Multiport valve distribution O-ring, 1.5"', 'each', 150),
  ('SP-MPV-Ring-2.0', 153, 'Multiport valve distribution O-ring, 2.0"', 'each', 200),
  ('SP-MPV-Union-1.5', 154, 'Multiport valve union, 1.5"', 'each', 800),
  ('SP-MPV-Union-2.0', 155, 'Multiport valve union, 2.0"', 'each', 1000),
  ('CLEQ-VH-B-13.5', 156, 'Bottom brush for 13.5" alu vacuum head', 'each', 300),
  ('CLEQ-VH-B-17.5', 157, 'Bottom brush for 17.5" alu vacuum head', 'each', 400),
  ('CLEQ-Hose Connector', 158, 'Hose connector, vacuum hose pipe, 32 mm and 38 mm', 'each', 150),
  ('CLEQ-Hose Cuff', 159, 'Hose cuff for 1.5" (38 mm) vacuum hose pipe', 'each', 150),
  ('CLEQ-VH-Hose Adaptor', 160, 'Hose adaptor for vacuum suction nozzle and hose pipe, 32 mm and 38 mm', 'each', 150),
  ('ACC-SS-STEP-ANTISLIP', 161, 'Ladder SS step, SS 304, dia 42 mm, with anti-slip rubber pad', 'each', 1200),
  ('ACC-SS-STEP-EMBOSSED', 162, 'Ladder SS step, SS 304, dia 42 mm, embossed', 'each', 1100);

-- Equipment: the items and quantities; the price is the Minder price × 2
create or replace function cac.equipment_details(p jsonb)
returns jsonb language plpgsql stable as $$
declare
  v_items jsonb := '[]';
  v_item jsonb;
  v_qty int;
  v_notes text := nullif(btrim(coalesce(p->>'notes', '')), '');
begin
  if jsonb_typeof(p) is distinct from 'object' or jsonb_typeof(p->'items') is distinct from 'array' or jsonb_array_length(p->'items') = 0 then
    perform cac.fail('Add at least one item from the Minder list.');
  end if;
  for v_item in select value from jsonb_array_elements(p->'items') loop
    if not exists (select 1 from cac.minder_item where code = v_item->>'code') then perform cac.fail('Choose the items from the Minder list.'); end if;
    begin v_qty := (v_item->>'qty')::int; exception when others then v_qty := null; end;
    if v_qty is null or v_qty < 1 or v_qty > 500 then perform cac.fail('Enter the quantity of each item (1 to 500).'); end if;
    v_items := v_items || jsonb_build_array(jsonb_build_object('code', v_item->>'code', 'qty', v_qty));
  end loop;
  if v_notes is not null and char_length(v_notes) > 2000 then perform cac.fail('Keep the notes under 2,000 characters.'); end if;
  return jsonb_build_object('items', v_items, 'notes', v_notes);
end $$;

create or replace function cac.equipment_build(p jsonb)
returns jsonb language plpgsql stable as $$
declare
  v_item jsonb;
  v_m cac.minder_item;
  v_sell numeric;
  v_amount numeric;
  v_sub numeric := 0;
  v_lines jsonb := '[]';
begin
  for v_item in select value from jsonb_array_elements(p->'items') loop
    select * into v_m from cac.minder_item where code = v_item->>'code';
    v_sell := v_m.minder_price * 2;
    v_amount := v_sell * (v_item->>'qty')::int;
    v_sub := v_sub + v_amount;
    v_lines := v_lines || jsonb_build_array(jsonb_build_object('code', v_m.code, 'name', v_m.description, 'unit', v_m.unit,
      'qty', (v_item->>'qty')::int, 'minderRate', v_m.minder_price, 'rate', v_sell, 'amount', v_amount));
  end loop;
  return jsonb_build_object('product', 'equipment', 'upgrades', '[]'::jsonb,
    'equipment', jsonb_build_object('notes', p->>'notes', 'multiplier', 2),
    'terms', (select terms from cac.frp_config where id = 1),
    'lines', v_lines, 'issues', '[]'::jsonb, 'subtotal', v_sub);
end $$;

create or replace function cac.eq_next_ref(p_name text)
returns text language plpgsql as $$
declare
  v_d date := (now() at time zone 'Asia/Kolkata')::date;
  v_words text[] := regexp_split_to_array(btrim(regexp_replace(coalesce(p_name, ''), '[^A-Za-z ]', '', 'g')), '\s+');
  v_initials text := upper(coalesce(left(v_words[1], 1), '') || coalesce(left(v_words[2], 1), ''));
  v_key text := to_char(v_d, 'YY') || '-' || to_char(v_d, 'Mon');
  v_n int;
begin
  if v_initials = '' then v_initials := 'CP'; end if;
  insert into cac.doc_counter (prefix, fy, n) values ('EQ', v_key, 1)
    on conflict (prefix, fy) do update set n = cac.doc_counter.n + 1 returning n into v_n;
  return format('EQ/%s/%s/%s/%s', v_initials, to_char(v_d, 'YY'), to_char(v_d, 'Mon'), case when v_n < 100 then lpad(v_n::text, 2, '0') else v_n::text end);
end $$;

create or replace function cac.equipment_generate(p_requirement uuid, p_actor uuid)
returns jsonb language plpgsql as $$
declare
  v_req cac.frp_requirement;
  v_staff cac.staff;
  v_prev cac.frp_quote;
  v_build jsonb;
  v_version int;
  v_ref text;
  v_today date := (now() at time zone 'Asia/Kolkata')::date;
  v_total numeric;
  v_quote jsonb;
begin
  select * into v_req from cac.frp_requirement where id = p_requirement for update;
  if not found then perform cac.fail('Requirement not found.', 'P0404'); end if;
  select * into v_staff from cac.staff where user_id = v_req.created_by;
  v_build := cac.equipment_build(v_req.details);
  v_total := (v_build->>'subtotal')::numeric;
  select * into v_prev from cac.frp_quote where requirement_id = p_requirement order by version desc limit 1;
  v_version := coalesce(v_prev.version, 0) + 1;
  v_ref := case when v_prev.id is null then cac.eq_next_ref(v_staff.name) else split_part(v_prev.reference, '-', 1) end || '-V' || v_version;
  update cac.frp_quote set status = 'superseded' where requirement_id = p_requirement and status <> 'superseded';
  v_quote := cac.put('frp_quote', jsonb_build_object(
    'name', format('%s · %s · Equipment, %s items', v_req.customer_name, v_req.location, jsonb_array_length(v_req.details->'items')),
    'reference', v_ref, 'requirement_id', p_requirement, 'version', v_version,
    'quote_date', v_today, 'valid_till', v_today + (v_build#>>'{terms,validity_days}')::int,
    'proposal', (v_build - 'lines' - 'issues' - 'subtotal') || jsonb_build_object(
      'customer', jsonb_build_object('name', v_req.customer_name, 'location', v_req.location, 'phone', v_req.phone, 'email', v_req.email, 'address', v_req.address),
      'requirement_number', v_req.number,
      'prepared_by', jsonb_build_object('name', v_staff.name, 'user_id', v_req.created_by),
      'discount', 0, 'total_before_gst', v_total),
    'lines', v_build->'lines', 'issues', '[]'::jsonb, 'subtotal', v_total, 'total', v_total,
    'payments', jsonb_build_array(jsonb_build_object('percent', 100, 'amount', v_total)),
    'status', 'approved', 'approved_by', p_actor, 'approved_at', now(), 'created_by', p_actor));
  update cac.frp_requirement set quote_id = (v_quote->>'id')::uuid, return_note = null, status = 'approved' where id = p_requirement;
  perform cac.log(p_actor, 'frp.quote_prepared', v_quote->>'id', jsonb_build_object('agent', 'Equipment quotation', 'reference', v_ref,
    'requirement', v_req.number, 'total', v_total));
  return v_quote;
end $$;

-- Consultancy: end user or architect format, custom price entered for the quotation
create or replace function cac.consultancy_details(p jsonb)
returns jsonb language plpgsql stable as $$
declare
  v_audience text := p->>'audience';
  v_project text := btrim(coalesce(p->>'project', ''));
  v_price numeric;
  v_notes text := nullif(btrim(coalesce(p->>'notes', '')), '');
begin
  if jsonb_typeof(p) is distinct from 'object' then perform cac.fail('Choose the consultancy format: end user or architect.'); end if;
  if v_audience not in ('end_user', 'architect') then perform cac.fail('Choose the consultancy format: end user or architect.'); end if;
  if char_length(v_project) not between 3 and 120 then perform cac.fail('Enter the project, for example "50 m × 12 m swimming pool, Shirwal".'); end if;
  if coalesce(p->>'price', '') !~ '^[0-9]{1,9}(\.[0-9]{1,2})?$' then perform cac.fail('Enter the consultancy price in rupees.'); end if;
  v_price := (p->>'price')::numeric;
  if v_price <= 0 then perform cac.fail('The consultancy price must be greater than zero.'); end if;
  if v_notes is not null and char_length(v_notes) > 2000 then perform cac.fail('Keep the notes under 2,000 characters.'); end if;
  return jsonb_build_object('audience', v_audience, 'project', v_project, 'price', v_price, 'notes', v_notes);
end $$;

create or replace function cac.consultancy_build(p jsonb, p_rates jsonb default '{}')
returns jsonb language plpgsql stable as $$
declare
  t jsonb := (select terms from cac.frp_config where id = 1);
  v_price numeric := (p->>'price')::numeric;
begin
  return jsonb_build_object('product', 'consultancy', 'upgrades', '[]'::jsonb,
    'consultancy', jsonb_build_object('audience', p->>'audience',
      'audienceName', case when p->>'audience' = 'architect' then 'Architects' else 'End user' end,
      'project', p->>'project', 'price', v_price, 'notes', p->>'notes'),
    'terms', coalesce(t, '{}') || jsonb_build_object('payment', jsonb_build_array(100)),
    'lines', jsonb_build_array(jsonb_build_object('code', 'consultancy_fee', 'name', 'Consultancy for ' || (p->>'project'), 'unit', 'job',
      'qty', 1, 'rate', v_price, 'list_rate', null, 'edited', false, 'amount', v_price)),
    'issues', '[]'::jsonb, 'subtotal', v_price);
end $$;

create or replace function cac.con_next_ref(p_name text)
returns text language plpgsql as $$
declare
  v_d date := (now() at time zone 'Asia/Kolkata')::date;
  v_words text[] := regexp_split_to_array(btrim(regexp_replace(coalesce(p_name, ''), '[^A-Za-z ]', '', 'g')), '\s+');
  v_initials text := upper(coalesce(left(v_words[1], 1), '') || coalesce(left(v_words[2], 1), ''));
  v_key text := to_char(v_d, 'YY') || '-' || to_char(v_d, 'Mon');
  v_n int;
begin
  if v_initials = '' then v_initials := 'CP'; end if;
  insert into cac.doc_counter (prefix, fy, n) values ('CON', v_key, 1)
    on conflict (prefix, fy) do update set n = cac.doc_counter.n + 1 returning n into v_n;
  return format('CON/%s/%s/%s/%s', v_initials, to_char(v_d, 'YY'), to_char(v_d, 'Mon'), case when v_n < 100 then lpad(v_n::text, 2, '0') else v_n::text end);
end $$;

create or replace function cac.consultancy_generate(p_requirement uuid, p_actor uuid)
returns jsonb language plpgsql as $$
declare
  v_req cac.frp_requirement;
  v_staff cac.staff;
  v_prev cac.frp_quote;
  v_build jsonb;
  v_version int;
  v_ref text;
  v_today date := (now() at time zone 'Asia/Kolkata')::date;
  v_total numeric;
  v_quote jsonb;
begin
  select * into v_req from cac.frp_requirement where id = p_requirement for update;
  if not found then perform cac.fail('Requirement not found.', 'P0404'); end if;
  select * into v_staff from cac.staff where user_id = v_req.created_by;
  v_build := cac.consultancy_build(v_req.details);
  v_total := (v_build->>'subtotal')::numeric;
  select * into v_prev from cac.frp_quote where requirement_id = p_requirement order by version desc limit 1;
  v_version := coalesce(v_prev.version, 0) + 1;
  v_ref := case when v_prev.id is null then cac.con_next_ref(v_staff.name) else split_part(v_prev.reference, '-', 1) end || '-V' || v_version;
  update cac.frp_quote set status = 'superseded' where requirement_id = p_requirement and status <> 'superseded';
  v_quote := cac.put('frp_quote', jsonb_build_object(
    'name', format('%s · %s · Consultancy (%s)', v_req.customer_name, v_req.location, case when v_req.details->>'audience' = 'architect' then 'architects' else 'end user' end),
    'reference', v_ref, 'requirement_id', p_requirement, 'version', v_version,
    'quote_date', v_today, 'valid_till', v_today + (v_build#>>'{terms,validity_days}')::int,
    'proposal', (v_build - 'lines' - 'issues' - 'subtotal') || jsonb_build_object(
      'customer', jsonb_build_object('name', v_req.customer_name, 'location', v_req.location, 'phone', v_req.phone, 'email', v_req.email, 'address', v_req.address),
      'requirement_number', v_req.number,
      'prepared_by', jsonb_build_object('name', v_staff.name, 'user_id', v_req.created_by),
      'discount', 0, 'total_before_gst', v_total),
    'lines', v_build->'lines', 'issues', '[]'::jsonb, 'subtotal', v_total, 'total', v_total,
    'payments', jsonb_build_array(jsonb_build_object('percent', 100, 'amount', v_total)),
    'status', 'approved', 'approved_by', p_actor, 'approved_at', now(), 'created_by', p_actor));
  update cac.frp_requirement set quote_id = (v_quote->>'id')::uuid, return_note = null, status = 'approved' where id = p_requirement;
  perform cac.log(p_actor, 'frp.quote_prepared', v_quote->>'id', jsonb_build_object('agent', 'Consultancy quotation', 'reference', v_ref,
    'requirement', v_req.number, 'total', v_total));
  return v_quote;
end $$;

-- FRP quotations: each requirement type goes to its own agent (the rest is as in 0023)
create or replace function cac.frp_generate(p_requirement uuid, p_actor uuid)
returns jsonb language plpgsql as $$
declare
  v_req cac.frp_requirement;
  v_staff cac.staff;
  v_prev cac.frp_quote;
  v_build jsonb;
  v_version int;
  v_ref text;
  v_today date := (now() at time zone 'Asia/Kolkata')::date;
  v_round numeric;
  v_sub numeric;
  v_discount numeric;
  v_total numeric;
  v_block text;
  v_direct boolean;
  v_quote jsonb;
begin
  select * into v_req from cac.frp_requirement where id = p_requirement for update;
  if not found then perform cac.fail('Requirement not found.', 'P0404'); end if;
  if v_req.type = 'jacuzzi_system' then return cac.jacuzzi_generate(p_requirement, p_actor); end if;
  if v_req.type = 'styling' then return cac.styling_generate(p_requirement, p_actor); end if;
  if v_req.type = 'waterproofing' then return cac.waterproof_generate(p_requirement, p_actor); end if;
  if v_req.type = 'equipment' then return cac.equipment_generate(p_requirement, p_actor); end if;
  if v_req.type = 'consultancy' then return cac.consultancy_generate(p_requirement, p_actor); end if;
  select * into v_staff from cac.staff where user_id = v_req.created_by;
  v_build := cac.frp_build(v_req.details, v_req.price_overrides);
  v_direct := v_req.direct_quote;
  v_round := coalesce((v_build#>>'{terms,round_to}')::numeric, 10);
  v_sub := (v_build->>'subtotal')::numeric;
  v_discount := least(v_req.discount, v_sub);
  v_total := round((v_sub - v_discount) / v_round) * v_round;
  if v_direct then
    select i->>'text' into v_block from jsonb_array_elements(v_build->'issues') i where i->>'level' = 'block' limit 1;
    if v_block is not null then perform cac.fail(v_block || ' Add it in Settings, then try again.'); end if;
  end if;
  select * into v_prev from cac.frp_quote where requirement_id = p_requirement order by version desc limit 1;
  v_version := coalesce(v_prev.version, 0) + 1;
  -- The base number is the first quotation's number; each version adds -V<n>
  v_ref := case when v_prev.id is null then cac.frp_next_ref(v_staff.name) else split_part(v_prev.reference, '-', 1) end || '-V' || v_version;
  update cac.frp_quote set status = 'superseded' where requirement_id = p_requirement and status <> 'superseded';
  v_quote := cac.put('frp_quote', jsonb_build_object(
    'name', format('%s · %s · %s × %s ft', v_req.customer_name, v_req.location, trim_scale((v_build#>>'{pool,length_ft}')::numeric), trim_scale((v_build#>>'{pool,width_ft}')::numeric)),
    'reference', v_ref, 'requirement_id', p_requirement, 'version', v_version,
    'quote_date', v_today, 'valid_till', v_today + (v_build#>>'{terms,validity_days}')::int,
    'proposal', (v_build - 'lines' - 'issues' - 'subtotal' - 'total') || jsonb_build_object(
      'customer', jsonb_build_object('name', v_req.customer_name, 'location', v_req.location, 'phone', v_req.phone, 'email', v_req.email, 'address', v_req.address),
      'requirement_number', v_req.number,
      'prepared_by', jsonb_build_object('name', v_staff.name, 'user_id', v_req.created_by),
      'discount', v_discount),
    'lines', v_build->'lines', 'issues', v_build->'issues', 'subtotal', v_build->'subtotal', 'total', v_total,
    'payments', cac.frp_payments(v_total, v_build#>'{terms,payment}'),
    'status', case when v_direct then 'approved' else 'draft' end, 'created_by', p_actor)
    || case when v_direct then jsonb_build_object('approved_by', p_actor, 'approved_at', now()) else '{}'::jsonb end);
  update cac.frp_requirement set quote_id = (v_quote->>'id')::uuid, return_note = null,
    status = case when v_direct then 'approved' else 'submitted' end where id = p_requirement;
  perform cac.log(p_actor, 'frp.quote_prepared', v_quote->>'id', jsonb_build_object('agent', 'FRP quotation agent', 'reference', v_ref,
    'requirement', v_req.number, 'total', v_quote->'total', 'auto', v_build->'auto', 'office_prices', v_req.price_overrides,
    'discount', v_discount, 'direct', v_direct));
  return v_quote;
end $$;

-- Submit: every requirement type. Every requirement is direct.
create or replace function cac.submit_frp_requirement(p_values jsonb, p_id uuid default null)
returns jsonb language plpgsql security definer set search_path = cac, public as $$
declare
  v_actor cac.staff := cac.require_role(auth.uid(), array['field','sales','commercial']);
  v_old cac.frp_requirement;
  v_type text := coalesce(nullif(p_values->>'type', ''), 'frp_pool');
  v_name text := btrim(coalesce(p_values->>'customer_name', ''));
  v_phone text := btrim(coalesce(p_values->>'phone', ''));
  v_email text := lower(btrim(coalesce(p_values->>'email', '')));
  v_location text := btrim(coalesce(p_values->>'location', ''));
  v_address text := btrim(coalesce(p_values->>'address', ''));
  v_referred text := btrim(coalesce(p_values->>'referred_by', ''));
  v_visit date;
  v_details jsonb;
  v_req jsonb;
  v_quote jsonb;
begin
  if v_type not in ('frp_pool', 'jacuzzi_system', 'styling', 'waterproofing', 'equipment', 'consultancy') then perform cac.fail('Choose the requirement type.'); end if;
  if char_length(v_name) not between 2 and 120 then perform cac.fail('Enter the customer name (2–120 characters).'); end if;
  if v_phone !~ '^\+?[0-9][0-9 ()-]{6,22}$' or char_length(regexp_replace(v_phone, '\D', '', 'g')) not between 10 and 13 then
    perform cac.fail('Enter the customer phone number (10 digits, or with the country code).');
  end if;
  if v_email <> '' and v_email !~ '^[^\s@]+@[^\s@]+\.[^\s@]+$' then perform cac.fail('Enter a valid email address, or leave it blank.'); end if;
  if char_length(v_location) not between 2 and 80 then perform cac.fail('Enter the site location (town or city).'); end if;
  if char_length(v_address) > 500 then perform cac.fail('Keep the site address under 500 characters.'); end if;
  if char_length(v_referred) > 120 then perform cac.fail('Keep "Referred by" under 120 characters.'); end if;
  if not cac.blank(p_values, 'visit_date') then
    if (p_values->>'visit_date') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' then perform cac.fail('Enter a valid visit date.'); end if;
    begin v_visit := (p_values->>'visit_date')::date; exception when others then perform cac.fail('Enter a valid visit date.'); end;
  end if;
  if v_type = 'jacuzzi_system' then
    v_details := cac.jacuzzi_details(p_values->'details');
  elsif v_type = 'styling' then
    v_details := cac.styling_details(p_values->'details');
  elsif v_type = 'waterproofing' then
    v_details := cac.waterproof_details(p_values->'details');
  elsif v_type = 'equipment' then
    v_details := cac.equipment_details(p_values->'details');
  elsif v_type = 'consultancy' then
    v_details := cac.consultancy_details(p_values->'details');
  else
    v_details := cac.frp_details(p_values->'details');
  end if;
  if p_id is not null then
    select * into v_old from cac.frp_requirement where id = p_id for update;
    if not found then perform cac.fail('Requirement not found.', 'P0404'); end if;
    if v_actor.role = 'field' and v_old.created_by <> v_actor.user_id then perform cac.fail('You can only change your own requirements.', '42501'); end if;
    if v_old.type <> v_type then perform cac.fail('A requirement cannot change its type. Enter a new requirement instead.'); end if;
  end if;
  v_req := cac.put('frp_requirement', jsonb_build_object(
      'id', p_id, 'name', v_name || ' · ' || v_location, 'number', coalesce(v_old.number, cac.next_no('REQ')), 'type', v_type,
      'customer_name', v_name, 'phone', v_phone, 'email', nullif(v_email, ''), 'location', v_location, 'address', nullif(v_address, ''),
      'referred_by', nullif(v_referred, ''), 'visit_date', v_visit, 'details', v_details, 'direct_quote', true,
      'status', 'submitted', 'return_note', null)
    || case when p_id is null then jsonb_build_object('created_by', v_actor.user_id) else '{}'::jsonb end);
  perform cac.log(v_actor.user_id, case when p_id is null then 'frp.requirement_submitted' else 'frp.requirement_changed' end, v_req->>'id',
    jsonb_build_object('number', v_req->>'number', 'direct', true, 'type', v_type));
  v_quote := cac.frp_generate((v_req->>'id')::uuid, v_actor.user_id);
  return jsonb_build_object('requirement', cac.get('frp_requirement', (v_req->>'id')::uuid), 'quote', v_quote);
end $$;

revoke all on function cac.equipment_details(jsonb) from public, anon, authenticated;
revoke all on function cac.equipment_build(jsonb) from public, anon, authenticated;
revoke all on function cac.eq_next_ref(text) from public, anon, authenticated;
revoke all on function cac.equipment_generate(uuid, uuid) from public, anon, authenticated;
revoke all on function cac.consultancy_details(jsonb) from public, anon, authenticated;
revoke all on function cac.consultancy_build(jsonb, jsonb) from public, anon, authenticated;
revoke all on function cac.con_next_ref(text) from public, anon, authenticated;
revoke all on function cac.consultancy_generate(uuid, uuid) from public, anon, authenticated;
