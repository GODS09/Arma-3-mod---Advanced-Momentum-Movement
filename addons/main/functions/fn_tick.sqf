if (!hasInterface) exitWith {};
if (isNil "amm_unloadHandler" && {!isNull findDisplay 46}) then {
    amm_unloadHandler = (findDisplay 46) displayAddEventHandler ["Unload", {call amm_fnc_shutdown}];
};
private _unit = player;
private _reason = switch (true) do {
    case (!(missionNamespace getVariable ["amm_enabled", false]) || amm_paused): {"disabled"};
    case (call amm_fnc_uiBlocked): {"ui"};
    default {[_unit] call amm_fnc_blocked};
};
if (_reason != "") exitWith {
    if (amm_reason != _reason) then { [_reason] call amm_fnc_reset };
};
private _now = time;
if (_unit isNotEqualTo amm_unit || (amm_lastProbe != amm_probe)) then {
    ["unit/mode"] call amm_fnc_reset;
    amm_unit = _unit;
    amm_lastProbe = amm_probe;
    amm_lastTime = _now;
};
amm_reason = "";
private _dt = _now - amm_lastTime;
if (_dt == 0) exitWith {};
if (_dt < 0 || (_dt > 0.2)) exitWith { ["gap"] call amm_fnc_reset };
amm_lastTime = _now;
if (amm_staminaMode == 0) then { amm_staminaConflict = objNull };
[_unit, amm_staminaMode == 1 && {!amm_probe}] call amm_fnc_stamina;

private _watch = amm_debug || amm_extended;
[[objNull,_unit] select _watch] call amm_fnc_damageHooks;
private _before = amm_state param [0,"ground"];
private _started = amm_state param [1,_now];
if (!amm_sliding || (amm_toggleMode != amm_slideToggle)) then {
    amm_toggleMode = amm_slideToggle;
    amm_slideHeld = false;
    amm_slideDown = false;
    amm_slideEdge = false;
    amm_cancelSlide = true;
};
private _frame = [_unit, _now, _dt] call amm_fnc_sample;
private _v = _frame select 3;
private _speed = _v distance2D [0,0];
private _options = call amm_fnc_options;
([amm_state, _frame, _options] call amm_fnc_step) params ["_state", "_target", "_event", ["_landed",false], ["_horn",false]];
amm_state = _state;
if (amm_slideToggle && {_event in ["timeout","slow","slopeLimit","impact","failed"]}) then {
    amm_slideHeld = false;
};
if (_before == "slide") then { amm_slideElapsed = _now - _started };
if (_event == "slide") then { amm_slideElapsed = 0 };
[_unit,_before,_state select 0,_event,_landed,_now,_frame select 12] call amm_fnc_motion;
if (_landed) then { amm_lastLanding = _now };
if (_horn) then { [_unit,_now] call amm_fnc_sound };
if (amm_debug || amm_extended) then {
    amm_surfaceInfo = [_frame select 12,amm_downhill,amm_slopeGravity,amm_maxSlope] call amm_fnc_slope;
    amm_effectiveDrag = amm_slideFriction * (_frame select 14);
    amm_material = _frame select 15;
};
if (_target isNotEqualTo [] && {!([_unit, _target] call amm_fnc_apply)}) exitWith {
    ["write rejected"] call amm_fnc_reset;
};
if (amm_debug) then {
    [_unit,_frame,_target,_event,_before] call amm_fnc_contactLog;
    [_frame select 9, _now, _frame select 2, _v, _target, _event] call amm_fnc_diagnostics;
} else { amm_trace = []; amm_history = []; amm_wasGround = _frame select 2; amm_afterLand = 0; amm_afterHit = 0 };
[amm_showSpeed || amm_extended, _speed] call amm_fnc_hud;
