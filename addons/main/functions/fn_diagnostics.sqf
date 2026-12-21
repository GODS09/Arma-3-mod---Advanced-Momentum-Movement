params ["_pos", "_now", "_ground", "_v", "_target", "_event"];
private _launch = _event in ["probe","jump","hop","slideJump"];
if (_launch && {amm_trace isNotEqualTo []}) then {
    [amm_trace, _now, _pos, true, _v, [], "land"] call amm_fnc_trace;
};
amm_trace = [amm_trace, _now, _pos, _ground, _v, _target, _event] call amm_fnc_trace;
if (_event != "" || {_now >= amm_nextLog && {amm_state select 0 != "ground"}}) then {
    private _requested = -1;
    if (_target isNotEqualTo []) then { _requested = _target distance2D [0,0] };
    diag_log format ["[AMM] t=%1 phase=%2 event=%3 ground=%4 measured=%5 requested=%6",
        _now, amm_state select 0, _event, _ground, _v distance2D [0,0], _requested];
    if ((_event != "") || {amm_state select 0 == "slide"}) then {
        diag_log format ["[AMM] motion=%1 surface=%2 slope=%3 friction=%4 carry=%5 elapsed=%6 anim=%7 sounds=%8 landedAt=%9",
            amm_motion,amm_material,amm_surfaceInfo,amm_effectiveDrag,amm_state param [9,[]],
            amm_slideElapsed,animationState amm_unit,amm_soundCount,amm_lastLanding];
    };
    amm_nextLog = _now + 0.25;
};
