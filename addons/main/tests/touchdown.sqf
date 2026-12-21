["VR slide via CBA with and without rifle", {
    if (isMultiplayer || {worldName != "VR"} || {!hasInterface}) exitWith {["local VR only"] call hemtt_fnc_fail};
    amm_debug = true;
    amm_extended = true;
    {
        _x params ["_class","_id"];
        private _unit = (createGroup west) createUnit [_class,[3100 + 8 * _forEachIndex,3100,0],[],0,"NONE"];
        selectPlayer _unit;
        sleep 2;
        diag_log format ["[AMM] stance before slide anim=%1 stance=%2 weapon=%3",animationState _unit,stance _unit,currentWeapon _unit];
        private _bind = ["Advanced Momentum Movement",_id] call CBA_fnc_getKeybind;
        private _pos = getPosASL _unit;
        private _t = time;
        [call (_bind select 3),"CBA slide down"] call hemtt_fnc_assert;
        private _frame = [_unit,time,0.01] call amm_fnc_sample;
        [_frame select [5,2],[true,true]] call hemtt_fnc_assertEq;
        [!amm_slideEdge && amm_slideHeld] call hemtt_fnc_assert;
        // Только разбег задаётся тестом. Поза, скорость и последующие кадры — реальный путь AMM.
        _frame set [3,[0,7,0]];
        private _out = [[],_frame,call amm_fnc_options] call amm_fnc_step;
        amm_state = _out select 0;
        [_out select 2,"slide"] call hemtt_fnc_assertEq;
        [_unit,true] call amm_fnc_pose;
        [[_unit,_out select 1] call amm_fnc_apply] call hemtt_fnc_assert;
        private _lowAt = -1;
        waitUntil {
            if (stance _unit == "CROUCH" && (_lowAt < 0)) then { _lowAt = time - _t };
            time - _t >= 0.9
        };
        private _pose = stance _unit;
        diag_log format ["[AMM] stance transition lowAt=%1 pose=%2 anim=%3",_lowAt,_pose,animationState _unit];
        private _panel = (uiNamespace getVariable ["amm_display",displayNull]) displayCtrl 7102;
        [ctrlShown _panel && {(ctrlText _panel) find "slide" >= 0},"HUD slide"] call hemtt_fnc_assert;
        waitUntil {
            if (stance _unit == "CROUCH" && (_lowAt < 0)) then { _lowAt = time - _t };
            amm_state param [0,""] != "slide" || {time - _t > 1.8}
        };
        _pose = stance _unit;
        private _elapsed = time - _t;
        private _distance = _pos distance2D _unit;
        call (_bind select 4);
        diag_log format ["[AMM] VR slide id=%1 weapon=%2 dt=%3 dxy=%4 pose=%5 released=%6 damage=%7 lowAt=%8",_id,currentWeapon _unit,_elapsed,_distance,_pose,!amm_slideHeld,damage _unit,_lowAt];
        [!amm_slideHeld && (_elapsed >= 1.49) && (_elapsed < 1.65) && (_distance > 8) && (_lowAt >= 0) && (_lowAt < _elapsed) && (_pose == "CROUCH"),_id] call hemtt_fnc_assert;
        sleep 0.5;
    } forEach [["B_Soldier_VR_F","amm_slideC"],["B_Soldier_F","amm_slideShiftC"]];
    amm_debug = false;
    amm_extended = false;
    sleep 0.15;
    [isNull amm_damageOwner,"dangling damage hooks"] call hemtt_fnc_assert;
}] call hemtt_fnc_test;

["VR wall and hold after stopping", {
    if (isMultiplayer || {worldName != "VR"} || {!hasInterface}) exitWith {["local VR only"] call hemtt_fnc_fail};
    private _unit = (createGroup west) createUnit ["B_Soldier_VR_F",[3450,3450,0],[],0,"NONE"];
    selectPlayer _unit;
    private _wall = "Land_CncWall4_F" createVehicleLocal [3450,3454,0];
    amm_debug = true;
    sleep 1;
    private _origin = getPosASL _unit;
    private _key = ["Advanced Momentum Movement","amm_slideC"] call CBA_fnc_getKeybind;
    call (_key select 3);
    private _frame = [_unit,time,0.01] call amm_fnc_sample;
    _frame set [3,[0,7,0]];
    private _out = [[],_frame,call amm_fnc_options] call amm_fnc_step;
    amm_state = _out select 0;
    [_unit,true] call amm_fnc_pose;
    [[_unit,_out select 1] call amm_fnc_apply] call hemtt_fnc_assert;
    sleep 1;
    private _distance = _origin distance2D _unit;
    diag_log format ["[AMM] WALL dxy=%1 speed=%2 phase=%3 wallDistance=%4",_distance,velocity _unit,amm_state param [0,""],_origin distance2D _wall];
    [(_distance > 1) && (_distance < 4) && {((velocity _unit) distance2D [0,0]) < 0.5} && {amm_state param [0,""] != "slide"},"blocked slide"] call hemtt_fnc_assert;
    call (_key select 4);
    amm_debug = false;
}] call hemtt_fnc_test;

["VR Bunny Hop without slide or forward input", {
    if (isMultiplayer || {worldName != "VR"} || {!hasInterface}) exitWith {["local VR only"] call hemtt_fnc_fail};
    private _unit = (createGroup west) createUnit ["B_Soldier_F",[3500,3500,0],[],0,"NONE"];
    selectPlayer _unit;
    sleep 1;
    private _jump = ["Advanced Momentum Movement","amm_jump"] call CBA_fnc_getKeybind;
    call (_jump select 3);
    private _frame = [_unit,time,0.01] call amm_fnc_sample;
    _frame set [3,[0,9.5,0]];
    private _cfg = call amm_fnc_options;
    _cfg set [7,0];
    private _out = [[],_frame,_cfg] call amm_fnc_step;
    amm_state = _out select 0;
    [[_unit,_out select 1] call amm_fnc_apply] call hemtt_fnc_assert;
    private _start = time;
    private _speeds = [];
    private _last = true;
    waitUntil {
        private _ground = isTouchingGround _unit;
        if (_last && !_ground) then { _speeds pushBack ((velocity _unit) distance2D [0,0]) };
        _last = _ground;
        count _speeds == 10 || {time - _start > 10.5}
    };
    call (_jump select 4);
    sleep 1.4;
    diag_log format ["[AMM] HOPS measured=%1 dxy=%2 damage=%3",_speeds,[3500,3500] distance2D _unit,damage _unit];
    [count _speeds,10] call hemtt_fnc_assertEq;
    [(_speeds select 9) > 11.2 && {damage _unit == 0} && {isTouchingGround _unit},str _speeds] call hemtt_fnc_assert;
}] call hemtt_fnc_test;

["VR landing matrix and raw reference", {
    if (isMultiplayer || {worldName != "VR"} || {!hasInterface}) exitWith {["local VR only"] call hemtt_fnc_fail};
    private _group = createGroup west;
    {
        _x params ["_kmh","_up",["_raw",false]];
        private _unit = _group createUnit ["B_Soldier_F", [3200 + 8 * _forEachIndex,3200,0], [], 0, "NONE"];
        selectPlayer _unit;
        amm_debug = true;
        amm_probe = _raw;
        sleep 0.45;
        private _start = time;
        private _base = getPosASL _unit;
        private _before = damage _unit;
        private _frame = [_unit,time,0.01] call amm_fnc_sample;
        _frame set [3,[0,_kmh / 3.6,0]];
        _frame set [8,_start];
        private _options = call amm_fnc_options;
        _options set [7,0];
        _options set [3,_up];
        amm_vertical = _up;
        private _initial = [[],_frame,_options] call amm_fnc_step;
        amm_state = _initial select 0;
        [[_unit,_initial select 1] call amm_fnc_apply,"initial velocity"] call hemtt_fnc_assert;
        private _approach = false;
        private _air = false;
        private _touch = [];
        private _prev = [];
        waitUntil {
            private _v = velocity _unit;
            private _ground = isTouchingGround _unit;
            if ((amm_state param [0,""]) == "landing") then { _approach = true };
            if (_air && _ground && {_touch isEqualTo []}) then {
                _touch = [_prev,diag_frameNo,_v,damage _unit];
            };
            if (!_ground) then {
                _air = true;
                _prev = [diag_frameNo,_v,(getPosATL _unit) select 2];
            };
            time - _start > (2 * _up / 9.81 + 0.32) || {!alive _unit}
        };
        private _delta = damage _unit - _before;
        diag_log format ["[AMM] MATRIX %1 up=%2 raw=%3 delta=%4 allowed=%5 touch=%6 end=%7 dxy=%8 landing=%9",_kmh,_up,_raw,_delta,isDamageAllowed _unit,_touch,velocity _unit,_base distance2D _unit,_approach];
        [_air && {_touch isNotEqualTo []} && {isDamageAllowed _unit},str _x] call hemtt_fnc_assert;
        if (!_raw) then {
            [_delta == 0 && (_kmh < 40 || _approach),str _x] call hemtt_fnc_assert;
        } else {
            [!_approach && (_delta > 0) && (amm_hitTime >= _start),"control, no change to engine damage"] call hemtt_fnc_assert;
        };
    } forEach [[20,4.5],[30,4.5],[35,4.5],[40,4.5],[45,4.5],[50,4.5],[60,4.5],[80,4.5],[100,4.5],[150,4.5],[45,2],[45,6],[45,4.5,true]];
    amm_vertical = 4.5;
    amm_probe = false;
    amm_debug = false;
    sleep 0.4;
}] call hemtt_fnc_test;
