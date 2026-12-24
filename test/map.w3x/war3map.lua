gg_trg_Sorceress_stops = nil
function InitGlobals()
end

function Trig_Sorceress_stops_Conditions()
if (not (GetIssuedOrderIdBJ() == String2OrderIdBJ("stop"))) then
return false
end
if (not (GetUnitTypeId(GetOrderedUnit()) == FourCC("hsor"))) then
return false
end
return true
end

function Trig_Sorceress_stops_Actions()
RemoveUnit(GetOrderedUnit())
end

function InitTrig_Sorceress_stops()
gg_trg_Sorceress_stops = CreateTrigger()
TriggerRegisterAnyUnitEventBJ(gg_trg_Sorceress_stops, EVENT_PLAYER_UNIT_ISSUED_ORDER)
TriggerAddCondition(gg_trg_Sorceress_stops, Condition(Trig_Sorceress_stops_Conditions))
TriggerAddAction(gg_trg_Sorceress_stops, Trig_Sorceress_stops_Actions)
end

function InitCustomTriggers()
InitTrig_Sorceress_stops()
end

function InitCustomPlayerSlots()
SetPlayerStartLocation(Player(0), 0)
SetPlayerColor(Player(0), ConvertPlayerColor(0))
SetPlayerRacePreference(Player(0), RACE_PREF_HUMAN)
SetPlayerRaceSkin(Player(0), RACE_PREF_RANDOM)
SetPlayerRaceSelectable(Player(0), true)
SetPlayerController(Player(0), MAP_CONTROL_USER)
end

function InitCustomTeams()
SetPlayerTeam(Player(0), 0)
end

function main()
SetCameraBounds(-3328.0 + GetCameraMargin(CAMERA_MARGIN_LEFT), -3584.0 + GetCameraMargin(CAMERA_MARGIN_BOTTOM), 3328.0 - GetCameraMargin(CAMERA_MARGIN_RIGHT), 3072.0 - GetCameraMargin(CAMERA_MARGIN_TOP), -3328.0 + GetCameraMargin(CAMERA_MARGIN_LEFT), 3072.0 - GetCameraMargin(CAMERA_MARGIN_TOP), 3328.0 - GetCameraMargin(CAMERA_MARGIN_RIGHT), -3584.0 + GetCameraMargin(CAMERA_MARGIN_BOTTOM))
SetDayNightModels("Environment\\DNC\\DNCLordaeron\\DNCLordaeronTerrain\\DNCLordaeronTerrain.mdl", "Environment\\DNC\\DNCLordaeron\\DNCLordaeronUnit\\DNCLordaeronUnit.mdl")
SetHDWaterParamsEx(0, 0, 0, false, 20, 0, 100, 10, 0, 50, 100, 100)
NewSoundEnvironment("Default")
SetAmbientDaySound("LordaeronSummerDay")
SetAmbientNightSound("LordaeronSummerNight")
SetMapMusic("Music", true, 0)
InitBlizzard()
InitGlobals()
InitCustomTriggers()
end

function config()
SetMapName("TRIGSTR_001")
SetMapDescription("TRIGSTR_003")
SetPlayers(1)
SetTeams(1)
SetGamePlacement(MAP_PLACEMENT_USE_MAP_SETTINGS)
DefineStartLocation(0, 0.0, -256.0)
InitCustomPlayerSlots()
SetPlayerSlotAvailable(Player(0), MAP_CONTROL_USER)
InitGenericPlayerSlots()
end

