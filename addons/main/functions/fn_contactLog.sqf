// Кольцевое окно ограничено тремя снимками. Полёт не пишет строку за кадр.
params ["_unit","_frame","_target","_event","_before"];
_frame params ["_now","_dt","_ground","_v"];
private _phase = amm_state select 0;
private _normal = _frame select 12;
private _vn = _v vectorDotProduct _normal;
private _vt = vectorMagnitude (_v vectorDiff (_normal vectorMultiply _vn));
private _row = [diag_frameNo,_now,_dt,_v,_v distance2D [0,0],_v select 2,vectorMagnitude _v,
    _ground,_frame select 11,_normal,_vn,_vt,animationState _unit,_before,_phase,_target,damage _unit];
if (_ground && {!amm_wasGround}) then {
    diag_log format ["[AMM] contact before %1",amm_history];
    diag_log format ["[AMM] contact first %1",_row];
    amm_afterLand = 3;
} else {
    if (amm_afterLand > 0) then {
        diag_log format ["[AMM] contact after %1",_row];
        amm_afterLand = amm_afterLand - 1;
    };
};
if (amm_afterHit > 0 && {diag_frameNo > amm_hitFrame}) then {
    diag_log format ["[AMM] damage after %1",_row];
    amm_afterHit = amm_afterHit - 1;
};
amm_wasGround = _ground;
amm_history pushBack _row;
if (count amm_history > 3) then { amm_history deleteAt 0 };
if ((_frame select 6) || {_event != "" && {_before == "slide" || {_frame select 5}}}) then {
    diag_log format ["[AMM] slide t=%1 held=%2 edge=%3 elapsed=%4 event=%5 wall=%6 pose=%7 motion=%8 applied=%9",
        _now,_frame select 5,_frame select 6,amm_slideElapsed,_event,_frame select 13,stance _unit,_row,(missionNamespace getVariable ["amm_appliedFrame",-1]) == diag_frameNo];
};
