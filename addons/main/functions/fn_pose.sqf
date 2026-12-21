// Отсутствие дополнительного PBO не влияет на физику.
params ["_unit","_enter"];
private _pose = missionNamespace getVariable ["amm_fnc_slidePose",{false}];
if (_enter) exitWith {
    if (amm_lowSlide && {isNull amm_poseOwner} && {[_unit,true] call _pose}) then {
        amm_poseOwner = _unit;
    };
};
private _owner = amm_poseOwner;
amm_poseOwner = objNull;
if (!isNull _owner) then { [_owner,false] call _pose };
