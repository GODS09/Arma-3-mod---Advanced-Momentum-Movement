// Одно штатное действие на переход. Не вмешиваемся, если игрок уже присел.
params ["_unit", "_enter"];
if (_enter) exitWith {
    if (!amm_lowSlide || {!isNull amm_poseOwner} || {stance _unit != "STAND"}
        || {([_unit] call amm_fnc_blocked) != ""} || {!isTouchingGround _unit}) exitWith {};
    private _weapon = currentWeapon _unit;
    if (_weapon != "" && {_weapon != primaryWeapon _unit || {!(_weapon isKindOf ["Rifle_Base_F", configFile >> "CfgWeapons"])}}) exitWith {};
    amm_poseOwner = _unit;
    _unit playActionNow "PlayerCrouch";
};
private _owner = amm_poseOwner;
amm_poseOwner = objNull;
if (isNull _owner || {([_owner] call amm_fnc_blocked) != ""}) exitWith {};
if (stance _owner in ["CROUCH","STAND"]) then {
    _owner playActionNow "PlayerStand";
};
