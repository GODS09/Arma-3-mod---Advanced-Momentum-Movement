params ["_key", "_down"];
// Событие отпускания обрабатывается даже при открытом интерфейсе.
if (missionNamespace getVariable ["amm_debug",false]) then {
    diag_log format ["[AMM] input t=%1 key=%2 down=%3 ui=%4 reason=%5 heldBefore=%6 edgeBefore=%7",time,_key,_down,call amm_fnc_uiBlocked,amm_reason,amm_slideHeld,amm_slideEdge];
};
if (!_down) exitWith {
    if (_key == "slide") then { amm_slideDown = false; if (!amm_slideToggle) then { amm_slideHeld = false } };
    if (_key == "jump") then { amm_jumpHeld = false };
    false
};
if (call amm_fnc_uiBlocked || {!(missionNamespace getVariable ["amm_enabled", false])}) exitWith {false};
if (_key == "toggle") exitWith {
    amm_paused = !(missionNamespace getVariable ["amm_paused", false]);
    ["toggle"] call amm_fnc_reset;
    true
};
if (amm_paused || {([player] call amm_fnc_blocked) != ""} || {player isNotEqualTo amm_unit}) exitWith {false};
if (_key == "slide") exitWith {
    if (!amm_sliding || amm_probe) exitWith {false};
    if (!amm_slideDown) then {
        amm_slideDown = true;
        amm_slideHeld = !amm_slideToggle || !amm_slideHeld;
        amm_slideEdge = amm_slideHeld;
        amm_cancelSlide = !amm_slideHeld;
    };
    true
};
if (!amm_jumpHeld) then {
    amm_jumpHeld = true;
    amm_press = time;
};
true
