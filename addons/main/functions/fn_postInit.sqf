if (!hasInterface) exitWith {};
if (!isNil "amm_handler") then { call amm_fnc_shutdown };
amm_paused = false;
amm_staminaOwner = objNull;
amm_poseOwner = objNull;
amm_staminaConflict = objNull;
amm_layer = "AMM_Speed" call BIS_fnc_rscLayer;
amm_lastProbe = false;
amm_nextLog = 0;
["init"] call amm_fnc_reset;
amm_endHandler = addMissionEventHandler ["Ended", {call amm_fnc_shutdown}];
amm_respawnHandler = addMissionEventHandler ["EntityRespawned", {
    params ["_unit", "_old"];
    if (_unit isEqualTo player || {_old isEqualTo amm_unit && {!isNull _old}}) then {
        ["respawn"] call amm_fnc_reset;
    };
}];
amm_handler = [{call amm_fnc_tick}, 0] call CBA_fnc_addPerFrameHandler;
