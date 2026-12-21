// Только собственный короткий прыжок на ту же почти горизонтальную опору.
// Нормаль задаёт скорость сближения. Не правим вертикаль и не смягчаем падение.
params ["_v","_normal","_height","_rise","_up","_dt"];
private _normalSpeed = -(_v vectorDotProduct _normal);
private _speed = _v distance2D [0,0];
if ((_normal select 2) < 0.999 || (_normalSpeed < 0.5) || {(_v select 2) >= 0}
    || {(_v select 2) < -_up - 0.5} || {abs (_rise - _height) > 0.15}
    || {_height > (0.27 max (_normalSpeed * _dt * 1.6 + 0.04))} || (_speed <= 8.5)) exitWith {[]};
private _scale = 8.5 / _speed;
[(_v select 0) * _scale,(_v select 1) * _scale,_v select 2]
