// Единственная точка записи скорости. Проверка повторяется непосредственно перед записью.
params ["_unit", "_velocity"];
if (_velocity isEqualTo [] || {([_unit] call amm_fnc_blocked) != ""}) exitWith {false};
if ((missionNamespace getVariable ["amm_appliedFrame", -1]) == diag_frameNo) exitWith {false};
amm_appliedFrame = diag_frameNo;
_unit setVelocity _velocity;
true
