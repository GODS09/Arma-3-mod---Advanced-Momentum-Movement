if (!hasInterface || {missionNamespace getVariable ["amm_registered", false]}) exitWith {};
amm_registered = true;
private _category = "Advanced Momentum Movement";
{
    _x params ["_name", "_kind", "_label", "_value"];
    [_name, _kind, _label, _category, _value, 0] call CBA_fnc_addSetting;
} forEach [
    ["amm_enabled", "CHECKBOX", "Включить AMM", true],
    ["amm_autoHop", "CHECKBOX", "Прыгать при удержании", true],
    ["amm_airControl", "CHECKBOX", "Управление в воздухе", true],
    ["amm_lowSlide", "CHECKBOX", "Приседать при подкате", true],
    ["amm_showSpeed", "CHECKBOX", "Спидометр", true],
    ["amm_kmh", "LIST", "Единицы скорости", [[1,0], ["км/ч","м/с"], 0]],
    ["amm_staminaMode", "LIST", "Выносливость", [[0,1], ["Как в миссии","Отключить штатную"], 0]],
    ["amm_minSpeed", "SLIDER", "Порог подката, м/с", [2,8,4.5,1]],
    ["amm_duration", "SLIDER", "Длительность подката, с", [0.2,1.5,0.75,2]],
    ["amm_friction", "SLIDER", "Трение, 1/с", [0,2,0.3,2]],
    ["amm_vertical", "SLIDER", "Отрыв, м/с", [2,7,4.5,1]],
    ["amm_slideBonus", "SLIDER", "Прибавка из подката, %", [0,35,15,1]],
    ["amm_hopBonus", "SLIDER", "Прибавка распрыжки, %", [0,20,6,1]],
    ["amm_window", "SLIDER", "Окно распрыжки, с", [0.05,0.3,0.16,2]],
    ["amm_buffer", "SLIDER", "Буфер прыжка и сочетания, с", [0,0.25,0.12,2]],
    ["amm_turn", "SLIDER", "Поворот в полёте, град/с", [0,180,85,0]],
    ["amm_accel", "SLIDER", "Разгон в полёте, м/с²", [0,4,1.2,1]],
    ["amm_limit", "SLIDER", "Предел разгона AMM, км/ч", [30,300,150,0]],
    ["amm_unlimited", "CHECKBOX", "Без лимита AMM", false],
    ["amm_debug", "CHECKBOX", "Диагностика в RPT", false],
    ["amm_probe", "CHECKBOX", ["Изолированный прыжок","Только один вертикальный импульс на нажатие. Штатная выносливость."], false]
];

// CBA сравнивает модификаторы точно. Каждое сочетание можно переназначить отдельно.
private _jump = {["jump", true] call amm_fnc_input};
private _release = {["jump", false] call amm_fnc_input};
private _slide = {["slide", true] call amm_fnc_input};
private _stop = {["slide", false] call amm_fnc_input};
{
    _x params ["_id", "_label", "_down", "_up", "_key", "_shift", "_ctrl", "_alt"];
    [_category, _id, _label, _down, _up, [_key, [_shift,_ctrl,_alt]]] call CBA_fnc_addKeybind;
} forEach [
    ["amm_slide", "Подкат", _slide, _stop, 29, false,true,false],
    ["amm_sprintSlide", "Подкат со спринтом", _slide, _stop, 29, true,true,false],
    ["amm_jump", "Прыжок", _jump, _release, 57, false,false,false],
    ["amm_sprintJump", "Прыжок со спринтом", _jump, _release, 57, true,false,false],
    ["amm_combo", "Прыжок с Ctrl", _jump, _release, 57, false,true,false],
    ["amm_sprintCombo", "Прыжок с Shift и Ctrl", _jump, _release, 57, true,true,false],
    ["amm_toggle", "Приостановить или возобновить AMM", {["toggle", true] call amm_fnc_input}, {}, 50, false,true,true]
];
