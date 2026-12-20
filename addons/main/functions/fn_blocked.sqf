// Пустая строка разрешает работу только с текущим локальным пехотинцем.
params ["_unit"];
if (!hasInterface || {isNull _unit} || (_unit isNotEqualTo player) || {!local _unit} || {!isPlayer _unit}) exitWith {"locality"};
if (!alive _unit || {lifeState _unit in ["INCAPACITATED", "DEAD", "DEAD-RESPAWN", "DEAD-SWITCHING"]} || {_unit getVariable ["ACE_isUnconscious", false]}) exitWith {"life"};
if (!isNull objectParent _unit || {!(_unit isKindOf "CAManBase")} || {!isNull attachedTo _unit}) exitWith {"vehicle"};
if (cameraOn isNotEqualTo _unit || {isRemoteControlling _unit} || {!isNull (remoteControlled _unit)}) exitWith {"camera"};
private _anim = toLowerANSI animationState _unit;
if (underwater _unit || {_anim find "swm" >= 0} || {_anim find "sdv" >= 0} || {_anim find "ssw" >= 0}) exitWith {"water"};
if (_anim find "ladder" >= 0 || {_anim find "para" >= 0} || {(getUnitFreefallInfo _unit) select 1}) exitWith {"ladder/freefall"};
if (stance _unit == "PRONE" || {stance _unit == "UNDEFINED" && {isTouchingGround _unit}}) exitWith {"stance"};
""
