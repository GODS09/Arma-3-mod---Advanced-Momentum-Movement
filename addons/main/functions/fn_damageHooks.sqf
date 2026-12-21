// На объекте с обработчиком миссии оставляем последним её HandleDamage.
params ["_unit"];
if (isNil "amm_damageOwner") then { amm_damageOwner = objNull };
if (amm_damageOwner isEqualTo _unit) exitWith {};
if (!isNull amm_damageOwner) then {
    if (amm_hdId >= 0) then { amm_damageOwner removeEventHandler ["HandleDamage",amm_hdId] };
    amm_damageOwner removeEventHandler ["Hit",amm_hitId];
};
amm_damageOwner = _unit;
if (isNull _unit) exitWith {};
amm_hdId = -1;
if (((_unit getEventHandlerInfo ["HandleDamage",0]) select 2) == 0) then {
    amm_hdId = _unit addEventHandler ["HandleDamage", {
        ["HandleDamage",_this] call amm_fnc_damageEvent;
        nil
    }];
} else {
    if (amm_debug) then {diag_log "[AMM] HandleDamage busy, observing Hit only"};
};
amm_hitId = _unit addEventHandler ["Hit", {
    ["Hit",_this] call amm_fnc_damageEvent;
}];
