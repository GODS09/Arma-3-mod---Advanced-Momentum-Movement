params ["_reason"];
if (missionNamespace getVariable ["amm_debug", false] && {_reason != (missionNamespace getVariable ["amm_reason", ""])}) then {
    diag_log format ["[AMM] reset t=%1 reason=%2", time, _reason];
};
amm_reason = _reason;
amm_state = [];
amm_trace = [];
amm_jumpHeld = false;
amm_slideHeld = false;
amm_slideEdge = false;
amm_press = -1;
amm_unit = objNull;
amm_lastTime = -1;
if (!isNil "amm_poseOwner") then { [objNull, false] call amm_fnc_pose };
if (!isNil "amm_staminaOwner") then { [objNull, false] call amm_fnc_stamina };
if (!isNil "amm_layer") then { [false] call amm_fnc_hud };
