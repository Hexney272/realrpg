-- Mozdulatok és a kézben tartott, földre tett kellékek. A nevek a játék saját animációi és tárgyai.
-- dict: animáció, clip: alapból 'base'. flag: 1 ismétlődik, 49 csak a felsőtest. kez: tárgy a jobb kézben, fold: tárgy maga előtt a földön
local function alap(s, nem) return 'ambient@scenarios@' .. s .. '@' .. (nem or 'male') .. '_a@average@base' end
Mozdulatok = {
    kassza      = { dict = alap('prop@cashregister@shopkeeper@registeropen@calm') },
    feszit      = { dict = alap('stand@inspect'), kez = 'prop_am_tool_crowbar_01a' },
    szef        = { dict = alap('kneel@inspect') },
    pakol       = { dict = alap('kneel@browse@box'), fold = 'prop_am_bag_player_duffle_gym_02a' },
    letesz      = { dict = alap('kneel@inspect@ground') },
    ultet       = { dict = alap('kneel@inspect@ground') },
    locsol      = { dict = alap('stand@wateringcan@planters', 'female'), kez = 'prop_am_wateringcan_01a' },
    tapoz       = { dict = alap('kneel@inspect@ground'), fold = 'prop_am_compost_01a' },
    metsz       = { dict = alap('kneel@weed') },
    asztal      = { dict = alap('stand@clean@table') },
    asztalnal   = { dict = alap('stand@inspect') },
    atad        = { dict = 'gameplay@interaction_ped@handover@robbery@victim@toss@default_01@rh@stand@bag_hip', clip = 'front_0', flag = 0, kez = 'prop_am_weed_bag_01a' },
    penztad     = { dict = 'gameplay@interaction_ped@handover@robbery@victim@toss@default_01@rh@stand@bag_hip', clip = 'front_0', flag = 0, kez = 'prop_am_com_cash_bundle_bagged_01a' },
    vizsgal     = { dict = alap('kneel@inspect@ground'), fold = 'prop_am_com_bag_firstaid_01a' },
    kotoz       = { dict = alap('kneel@inspect'), fold = 'prop_am_com_bag_firstaid_01a' },
    motoz       = { dict = alap('stand@inspect') },
    ir          = { dict = alap('stand@clipboard@inventory'), kez = 'prop_am_cs_police_notepad_01a' },
    sopor       = { dict = alap('stand@rake'), },
    kincs       = { dict = alap('kneel@browse@box'), fold = 'prop_am_con_chest_lockup_01a' },
    bilincs     = { dict = 'gameplay@interaction_ped@surrender@idle', clip = 'idle', flag = 49 },
    fekszik     = { dict = alap('lying@ground@facedown@sleep') },
}
