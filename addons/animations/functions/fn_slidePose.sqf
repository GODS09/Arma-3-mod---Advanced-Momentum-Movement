// Пара штатных состояний для текущего оружия. Только один запрос на границу.
params ["_unit","_enter"];
if (([_unit] call amm_fnc_blocked) != "") exitWith {false};
private _weapon = currentWeapon _unit;
private _pair = switch (true) do {
    case (_weapon == ""): {["AmovPsitMstpSnonWnonDnon_ground","AmovPercMstpSnonWnonDnon"]};
    case (_weapon == handgunWeapon _unit): {["AmovPsitMstpSnonWpstDnon_ground","AmovPercMstpSrasWpstDnon"]};
    case (_weapon == primaryWeapon _unit): {
        if (weaponLowered _unit) then {
            ["AmovPsitMstpSlowWrflDnon","AmovPercMstpSlowWrflDnon"]
        } else {
            ["AmovPsitMstpSrasWrflDnon","AmovPercMstpSrasWrflDnon"]
        }
    };
    default {[]};
};
if (_pair isEqualTo []) exitWith {false};
if (_enter && {stance _unit != "STAND" || {!isTouchingGround _unit}}) exitWith {false};
if (!_enter && {toLowerANSI animationState _unit find "amovpsit" != 0}) exitWith {false};
private _move = _pair select ([1,0] select _enter);
if (!isClass (configFile >> "CfgMovesMaleSdr" >> "States" >> _move)) exitWith {false};
_unit switchMove [_move,0,[0.8,1] select _enter,false];
true
