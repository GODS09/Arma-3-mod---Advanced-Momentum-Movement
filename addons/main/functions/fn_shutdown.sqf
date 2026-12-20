if (!hasInterface || {isNil "amm_handler"}) exitWith {};
[amm_handler] call CBA_fnc_removePerFrameHandler;
amm_handler = nil;
removeMissionEventHandler ["Ended", amm_endHandler];
removeMissionEventHandler ["EntityRespawned", amm_respawnHandler];
if (!isNil "amm_unloadHandler") then {
    (findDisplay 46) displayRemoveEventHandler ["Unload", amm_unloadHandler];
    amm_unloadHandler = nil;
};
["unload"] call amm_fnc_reset;
