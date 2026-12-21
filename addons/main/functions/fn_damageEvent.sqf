// Наблюдение без числового ответа. Не записываем имена или сетевые идентификаторы.
params ["_kind","_args"];
private _unit = _args select 0;
if (!hasInterface || (_unit isNotEqualTo player) || {!local _unit} || (_unit isNotEqualTo amm_unit)) exitWith {};
private _hd = _kind == "HandleDamage";
private _source = _args select 1;
private _projectile = "";
if (_hd) then {
    _source = _args select 3;
    _projectile = _args select 4;
};
private _label = typeOf _source;
if (isNull _source) then { _label = "нет источника" };
if (_source isEqualTo _unit) then { _label = "сам игрок" };
if (_projectile != "") then { _label = _label + " / " + _projectile };
private _new = diag_frameNo != amm_hitFrame;
if (_new) then {
    amm_hitInterval = [-1,time - amm_hitTime] select (amm_hitTime >= 0);
    amm_hitTime = time;
    amm_hitFrame = diag_frameNo;
    amm_hitKinds = [];
    amm_lastSource = _label;
};
if (_kind in amm_hitKinds || {_hd && {(_args select 1) != ""}}) exitWith {};
amm_hitKinds pushBack _kind;
if (_projectile != "" || {_kind == "Hit" && (amm_lastSource == "нет источника")}) then { amm_lastSource = _label };
if (!amm_debug) exitWith {};
private _v = velocity _unit;
private _pos = getPosASL _unit;
private _floor = [_unit,_pos] call amm_fnc_surface;
if (count amm_hitKinds == 1) then {
    diag_log format ["[AMM] damage before %1",amm_history];
};
diag_log format ["[AMM] %1 t=%2 frame=%3 interval=%4 source=%5 projectile=%6 amount=%7 context=%8",_kind,time,diag_frameNo,amm_hitInterval,_label,_projectile,_args select 2,_args param [9,-1]];
diag_log format ["[AMM] damage at v=%1 xy=%2 z=%3 total=%4 ground=%5 height=%6 anim=%7 phase=%8 damage=%9",_v,_v distance2D [0,0],_v select 2,vectorMagnitude _v,isTouchingGround _unit,_floor select 0,animationState _unit,amm_state param [0,"ground"],damage _unit];
amm_afterHit = 3;
