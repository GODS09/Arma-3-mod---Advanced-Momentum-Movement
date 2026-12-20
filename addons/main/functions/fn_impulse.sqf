// Вертикальный импульс однократный. Отрицательный предел отключает ограничение.
params ["_velocity", "_up", ["_bonus", 0], ["_limit", -1]];
_velocity params ["_xSpeed", "_ySpeed"];
private _speed = sqrt (_xSpeed ^ 2 + _ySpeed ^ 2);
if (_speed <= 0 || (_bonus <= 0)) exitWith {[_xSpeed, _ySpeed, _up]};
private _gain = _speed * _bonus;
if (_limit >= 0) then { _gain = _gain min ((_limit - _speed) max 0) };
private _scale = 1 + _gain / _speed;
[_xSpeed * _scale, _ySpeed * _scale, _up]
