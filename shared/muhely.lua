-- Műhelyek: javítás és tuning. A helyek és alkatrészek nevei a játék sajátjai; forrás: XEL framework, xel_mechanic (LGPL-3.0-or-later).
-- { hely a játékban, név, ár, fajta, névelőtag, nézet, társ-hely }  fajta: szin, felulet, anyag, resz, fokozat, feny
Muhely = {
    -- Javítás ára, az autó értéke szerint szorozva (arAlap + vételár / 100000, legfeljebb arFelso): alap + a kaszni és a motor hiányzó része + darabonként
    javitas = { alap = 60, kaszni = 1400, motor = 1100, gumi = 90, ajto = 190, ablak = 65, arAlap = 0.4, arFelso = 1.6 },
    mosas = 25, leszereles = 0.25,   -- egy alkatrész levétele az ára ekkora része
    behozatal = 180,                 -- ha a műhely a garázsból hozatja el
    egyeb = 600,                     -- amit a játék kínál, de az alábbi listában nincs benne
    ido = 5000,
    csoportok = {
        { 'paint', 'Fényezés', 'front34', {
            { 'paint1_colour', 'Fényezés', 900, 'szin', 'cmn_paint1_colour_', 'front34', { 'paint1_specular', 'cmn_paint1_specular_' } },
            { 'paint1_type', 'Fényezés felülete', 400, 'felulet', 'cmn_paint1_type_', 'front34' },
            { 'paint2_colour', 'Második szín', 600, 'szin', 'cmn_paint2_colour_', 'front34', { 'paint2_specular', 'cmn_paint2_specular_' } },
            { 'paint2_type', 'Második szín felülete', 300, 'felulet', 'cmn_paint2_type_', 'front34' },
            { 'paint3_colour', 'Harmadik szín', 400, 'szin', 'cmn_paint3_colour_', 'front34', { 'paint3_specular', 'cmn_paint3_specular_' } },
            { 'paint3_type', 'Harmadik szín felülete', 200, 'felulet', 'cmn_paint3_type_', 'front34' },
            { 'respray_ext_roof_colour', 'Tető színe', 400, 'szin', 'cmn_respray_ext_roof_colour_', 'roof' },
        } },
        { 'livery', 'Matricák', 'side', {
            { 'livery', 'Fólia', 1100, 'resz', 'cmm_livery_x_lyr1_fill_', 'side' },
            { 'livery_layer_2', 'Csíkok', 800, 'resz', '', 'side' },
        } },
        { 'wheels', 'Kerekek', 'wheel', {
            { 'rims', 'Felnik', 1500, 'resz', '', 'wheel' },
            { 'wheel_rim_size', 'Felniméret', 600, 'meret', 'cmn_statmod_rim_size_', 'wheel' },
            { 'respray_wheel_rim1_colour', 'Felni színe', 400, 'szin', 'cmn_respray_wheel_rim1_colour_', 'wheel' },
            { 'respray_wheel_rim1_type', 'Felni felülete', 200, 'felulet', 'cmn_respray_wheel_rim1_type_', 'wheel' },
            { 'respray_wheel_rim2_colour', 'Felni második színe', 300, 'szin', 'cmn_respray_wheel_rim2_colour_', 'wheel' },
            { 'respray_wheel_rim3_colour', 'Felni harmadik színe', 300, 'szin', 'cmn_respray_wheel_rim3_colour_', 'wheel' },
            { 'tyres', 'Gumik', 600, 'resz', '', 'wheel' },
            { 'tyres_sidewall_sticker', 'Gumifelirat', 120, 'resz', '', 'wheel' },
            { 'calipers', 'Féknyergek', 700, 'resz', '', 'wheel' },
            { 'respray_wheel_brake_caliper', 'Féknyereg színe', 200, 'anyag', 'cmn_respray_brake_caliper_', 'wheel', 'brake_caliper' },
            { 'brakediscs', 'Féktárcsák', 700, 'resz', '', 'wheel' },
        } },
        { 'body', 'Karosszéria', 'front34', {
            { 'bonnet', 'Motorháztető', 900, 'resz', '', 'bonnet' },
            { 'bumper_f', 'Első lökhárító', 900, 'resz', '', 'front' },
            { 'splitter', 'Splitter', 600, 'resz', '', 'front' },
            { 'bullbars', 'Gallytörő', 700, 'resz', '', 'front' },
            { 'skidplate', 'Haspajzs', 400, 'resz', '', 'front' },
            { 'intakes', 'Légbeömlők', 1500, 'resz', '', 'bonnet' },
            { 'skirt_splitter', 'Küszöbspoiler', 600, 'resz', '', 'side' },
            { 'wing_mirrors', 'Tükrök', 300, 'resz', '', 'front34' },
            { 'roof_attachments', 'Tetőre', 700, 'resz', '', 'roof' },
            { 'bumper_r', 'Hátsó lökhárító', 900, 'resz', '', 'rear' },
            { 'diffuser', 'Diffúzor', 600, 'resz', '', 'rear' },
            { 'exhaust', 'Kipufogó', 800, 'resz', '', 'rear' },
            { 'spoiler', 'Spoiler', 900, 'resz', '', 'rear34' },
            { 'truckbed_accessories', 'Plató kiegészítői', 700, 'resz', '', 'rear34' },
            { 'towing', 'Vonóhorog', 300, 'resz', '', 'rear' },
        } },
        { 'materials', 'Anyagok', 'front34', {
            { 'respray_ext_bonnet', 'Motorháztető anyaga', 700, 'anyag', 'cmn_respray_ext_bonnet_', 'bonnet', 'ext_bonnet' },
            { 'respray_ext_bumper_f', 'Első lökhárító anyaga', 450, 'anyag', 'cmn_respray_ext_bumper_f_', 'front', 'ext_bumper_f' },
            { 'respray_ext_bumper_r', 'Hátsó lökhárító anyaga', 450, 'anyag', 'cmn_respray_ext_bumper_r_', 'rear', 'ext_bumper_r' },
            { 'respray_ext_mirrors', 'Tükrök anyaga', 250, 'anyag', 'cmn_respray_ext_mirrors_', 'front34', 'ext_mirrors' },
            { 'respray_ext_trim1', 'Díszítés anyaga', 350, 'anyag', 'cmn_respray_ext_trim1_', 'front34', 'ext_trim1' },
            { 'respray_ext_spoiler_body', 'Spoiler anyaga', 350, 'anyag', 'cmn_respray_ext_spoiler_body_', 'rear34', 'ext_spoiler_body' },
            { 'respray_eng_exh_tips', 'Kipufogóvég anyaga', 250, 'anyag', 'cmn_respray_eng_exh_tips_', 'rear', 'eng_exh_tips' },
        } },
        { 'lights', 'Fények', 'front', {
            { 'headlights', 'Fényszórók', 350, 'feny', 'cmn_lightmod_c_headlights_', 'front' },
            { 'neonlights_side', 'Oldalsó neonok', 500, 'feny', 'cmn_lightmod_neonlights_side_', 'side' },
            { 'neonlights_front', 'Első neon', 300, 'feny', 'cmn_lightmod_neonlights_front_', 'front' },
            { 'neonlights_back', 'Hátsó neon', 300, 'feny', 'cmn_lightmod_neonlights_back_', 'rear' },
            { 'window_tints', 'Ablakfólia', 400, 'feny', 'cmn_window_tints_', 'side' },
            { 'lights_roof', 'Tetőlámpák', 500, 'resz', '', 'roof' },
            { 'exhaust_vfx', 'Kipufogóláng', 600, 'feny', 'cmn_exhaust_vfx_colorized_flames_', 'rear' },
        } },
        { 'inside', 'Belső', 'inside', {
            { 'respray_int_swatch1_colour', 'Fő kárpit', 350, 'szin', 'cmn_respray_int_swatch1_colour_', 'inside' },
            { 'respray_int_swatch2_colour', 'Második kárpit', 300, 'szin', 'cmn_respray_int_swatch2_colour_', 'inside' },
            { 'respray_int_swatch3_colour', 'Harmadik kárpit', 250, 'szin', 'cmn_respray_int_swatch3_colour_', 'inside' },
            { 'respray_int_swatch4_colour', 'Negyedik kárpit', 250, 'szin', 'cmn_respray_int_swatch4_colour_', 'inside' },
            { 'respray_int_stitching', 'Varrás', 150, 'szin', 'cmn_respray_int_stitching_colour_', 'inside' },
            { 'seats', 'Ülések', 900, 'resz', '', 'seats' },
            { 'steering', 'Kormány', 400, 'resz', '', 'inside' },
            { 'interior_shifter_head', 'Váltógomb', 120, 'resz', '', 'inside' },
            { 'rollcage', 'Bukócső', 1100, 'resz', '', 'seats' },
        } },
        { 'power', 'Motor', 'engine', {
            { 'engine', 'Motor', 3000, 'fokozat', 'cmn_statmod_engine', 'engine' },
            { 'boost', 'Turbó', 3500, 'fokozat', 'cmn_statmod_induction_', 'engine' },
            { 'airfilter', 'Légszűrő', 800, 'fokozat', 'cmn_statmod_airfilter_', 'engine' },
        } },
    },
}
