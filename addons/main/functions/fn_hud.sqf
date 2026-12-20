disableSerialization;
params ["_show", ["_speed", 0]];
private _display = uiNamespace getVariable ["amm_display", displayNull];
if (!_show) exitWith {
    if (!isNull _display) then { amm_layer cutText ["", "PLAIN"] };
    amm_nextHud = 0;
};
if (diag_tickTime < amm_nextHud) exitWith {};
amm_nextHud = diag_tickTime + 0.1;
if (isNull _display) then {
    amm_layer cutRsc ["amm_speed", "PLAIN", 0, false];
    _display = uiNamespace getVariable ["amm_display", displayNull];
};
if (isNull _display) exitWith {};
private _value = [_speed, _speed * 3.6] select amm_kmh;
private _unit = ["м/с", "км/ч"] select amm_kmh;
(_display displayCtrl 7101) ctrlSetText format ["%1 %2", _value toFixed 1, _unit];
