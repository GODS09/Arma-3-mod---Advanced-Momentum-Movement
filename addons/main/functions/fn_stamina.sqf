params ["_unit", "_disable"];
// Запоминаем только собственное изменение. Отмена со стороны миссии имеет приоритет.
if (amm_staminaOwner isNotEqualTo objNull) then {
    private _owner = amm_staminaOwner;
    if (!local _owner || {isStaminaEnabled _owner}) then {
        amm_staminaConflict = _owner;
        amm_staminaOwner = objNull;
        if (amm_debug) then { diag_log "[AMM] stamina ownership lost" };
    } else {
        if (!_disable || (_owner isNotEqualTo _unit)) then {
            _owner enableStamina true;
            amm_staminaOwner = objNull;
        };
    };
};
if (!_disable || {isNull _unit} || (_unit isNotEqualTo player) || {!local _unit}) exitWith {};
if (isNull amm_staminaOwner && (_unit isNotEqualTo amm_staminaConflict)) then {
    if (!isStaminaEnabled _unit) exitWith { amm_staminaConflict = _unit };
    _unit enableStamina false;
    amm_staminaOwner = _unit;
};
