// Состояние презентации независимо от логики импульса. На одном входе
// допускается один переход в позу. При внешней смене анимации её не переигрываем.
params ["_unit","_before","_phase","_event","_landed","_now","_normal"];
private _compatible = (_normal select 2) >= (cos amm_poseSlope) - 0.00001;
if (_event == "slide") then {
    amm_motion = ["Slide Enter","Slide Landing"] select _landed;
    amm_motionTime = _now;
    if (_compatible) then { [_unit,true] call amm_fnc_pose };
} else {
    if (_event == "slideJump" || (_before == "slide" && (_phase != "slide"))) then {
        amm_motion = ["Slide Exit","Slide Jump"] select (_event == "slideJump");
        amm_motionTime = _now;
    } else {
        if (_now - amm_motionTime >= 0.22) then {
            amm_motion = ["idle","Slide Loop"] select (_phase == "slide");
        };
    };
};
if (!isNull amm_poseOwner && {_phase != "slide" || !_compatible || {!amm_lowSlide}}) then {
    [_unit,false] call amm_fnc_pose;
};
