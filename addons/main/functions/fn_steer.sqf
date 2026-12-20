// Ось вправо положительна. В Arma север — Y, восток — X, углы в градусах.
params ["_v", "_axis", "_dt", "_turn", "_accel", "_limit"];
_v params ["_vx", "_vy", "_vz"];
private _speed = sqrt (_vx ^ 2 + _vy ^ 2);
if (_speed <= 0 || (_axis == 0) || (_dt <= 0)) exitWith {_v};
private _angle = _axis * _turn * _dt;
private _gain = _accel * abs _axis * _dt;
if (_limit >= 0) then { _gain = _gain min ((_limit - _speed) max 0) };
private _scale = (_speed + _gain) / _speed;
private _sin = sin _angle;
private _cos = cos _angle;
[(_vx * _cos + _vy * _sin) * _scale, (_vy * _cos - _vx * _sin) * _scale, _vz]
