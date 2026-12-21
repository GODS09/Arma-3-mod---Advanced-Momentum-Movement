// Включает реальный SQF расчёта. Нормали задаёт тест, не движок рельефа.
["Slope matrix at 30 60 120 Hz", {
    private _cfg = call amm_fnc_options;
    private _lastG = -1;
    {
        private _angle = _x;
        private _normal = [0,sin _angle,cos _angle];
        private _down = [0,cos _angle,-sin _angle];
        private _grade = [_normal,true,1,60] call amm_fnc_slope;
        private _g = _grade select 2;
        private _strength = vectorMagnitude _g;
        [(_grade select 3) && (_strength > _lastG),str _grade] call hemtt_fnc_assert;
        [abs (_strength - 9.81 * sin _angle) < 0.001 && {abs (_normal vectorDotProduct _g) < 0.001}] call hemtt_fnc_assert;
        _lastG = _strength;
        private _start = [[],[0,0.02,true,[0,0,0],0,true,true,false,-1,[],0,0,_normal,false],_cfg] call amm_fnc_step;
        [(_start select 2) == "slide",_angle >= 10,str _grade] call hemtt_fnc_assertEq;
        private _reference = [];
        {
            private _fps = _x;
            private _sample = [];
            {
                private _v = _x vectorMultiply 4;
                for "_i" from 1 to (_fps / 2) do {
                    _v = [_v,_normal,_g,1 / _fps,0,0,0.15,0.002,63,150 / 3.6] call amm_fnc_slide;
                };
                [abs (_v vectorDotProduct _normal) < 0.001,str _v] call hemtt_fnc_assert;
                _sample pushBack _v;
            } forEach [_down,_down vectorMultiply -1,[1,0,0]];
            if (_reference isEqualTo []) then { _reference = _sample };
            {
                [(_x distance (_reference select _forEachIndex)) < 0.002,str [_angle,_fps,_x]] call hemtt_fnc_assert;
            } forEach _sample;
            private _speed = (_sample select 0) vectorDotProduct _down;
            [_speed > 4,_angle > 0,str _sample] call hemtt_fnc_assertEq;
            [((_sample select 1) vectorDotProduct _down) > -4] call hemtt_fnc_assert;
            [((_sample select 2) vectorDotProduct _down) > 0.01,_angle > 0] call hemtt_fnc_assertEq;
            if (_fps == 60) then {diag_log format ["[AMM] GRADE deg=%1 g=%2 down=%3 up=%4 across=%5",_angle,_strength,_speed,(_sample select 1) vectorDotProduct _down,(_sample select 2) vectorDotProduct _down]};
        } forEach [30,60,120];
    } forEach [0,5,10,15,20,30,45,60];
}] call hemtt_fnc_test;

["Slide material switch brake and limits", {
    private _cfg = call amm_fnc_options;
    private _v = [0,7,0];
    private _frame = [0,0.02,true,_v,0,true,true,false,-1,[],0,0,[0,0,1],false,1];
    private _out = [[],_frame,_cfg] call amm_fnc_step;
    _frame set [0,4];
    _frame set [6,false];
    _frame set [3,_out select 1];
    private _normal = [_out select 0,_frame,_cfg] call amm_fnc_step;
    [(_normal select 0) select 0,"slide"] call hemtt_fnc_assertEq;
    _frame set [14,1.5];
    private _soft = [_out select 0,_frame,_cfg] call amm_fnc_step;
    [vectorMagnitude (_soft select 1) < vectorMagnitude (_normal select 1)] call hemtt_fnc_assert;
    _frame set [10,1];
    private _brake = [_out select 0,_frame,_cfg] call amm_fnc_step;
    [vectorMagnitude (_brake select 1) < vectorMagnitude (_soft select 1)] call hemtt_fnc_assert;
    _frame set [12,[0,sin 65,cos 65]];
    [([_out select 0,_frame,_cfg] call amm_fnc_step) select 1,[]] call hemtt_fnc_assertEq;
    _frame set [10,0];
    _frame set [12,[0,sin 30,cos 30]];
    _frame set [6,true];
    _frame set [3,[0,0,0]];
    _cfg set [19,false];
    [([[],_frame,_cfg] call amm_fnc_step) select 1,[]] call hemtt_fnc_assertEq;
    _cfg set [19,true];
    _cfg set [18,false];
    _frame set [3,_v];
    [([[],_frame,_cfg] call amm_fnc_step) select 1,[]] call hemtt_fnc_assertEq;
}] call hemtt_fnc_test;

["Slide landing buffer replay and sound edge", {
    private _cfg = call amm_fnc_options;
    private _air = ["flight",0,-1,true,-1,-1,false,[0,7,-3]];
    private _pressed = [_air,[0.84,0.02,false,[0,7,-4],0,true,true,false,-1],_cfg] call amm_fnc_step;
    private _contact = [0.9,0.02,true,[0,7,0],0,false,false,false,-1];
    private _touch = [_pressed select 0,_contact,_cfg] call amm_fnc_step;
    [!(_touch select 3) && {!(_touch select 4)}] call hemtt_fnc_assert;
    _contact set [0,0.92];
    private _slide = [_touch select 0,_contact,_cfg] call amm_fnc_step;
    [_slide select 2,"slide"] call hemtt_fnc_assertEq;
    [(_slide select 3) && {!(_slide select 4)}] call hemtt_fnc_assert;
    [abs (((_slide select 1) select 1) - 7.7) < 0.001] call hemtt_fnc_assert;
    _contact set [7,true];
    private _repeat = [_touch select 0,_contact,_cfg] call amm_fnc_step;
    [_repeat select 2,"slideJump"] call hemtt_fnc_assertEq;
    [abs (((_repeat select 1) select 1) - 8.4) < 0.001] call hemtt_fnc_assert;
    [_repeat select 4] call hemtt_fnc_assert;
    [!(([_repeat select 0,_contact,_cfg] call amm_fnc_step) select 4)] call hemtt_fnc_assert;
    _contact set [2,false];
    [!(([_touch select 0,_contact,_cfg] call amm_fnc_step) select 4)] call hemtt_fnc_assert;
    _contact set [2,true];
    _contact set [7,false];
    _contact set [5,true];
    _cfg set [23,false];
    _cfg set [24,0];
    [([_touch select 0,_contact,_cfg] call amm_fnc_step) select 2,"land"] call hemtt_fnc_assertEq;
}] call hemtt_fnc_test;
