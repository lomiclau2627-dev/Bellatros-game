class_name NucleoVisualDatos
## Configuración visual de los núcleos de Meditar. Solo datos: para añadir grados, colores o estrellas
## basta con tocar este archivo (o NucleosDatos.COLORES_MAGICO / ESTRELLAS). La lógica está en
## scripts/nucleo_meditar.gd. Recursos preparados con tools/preparar_meditar.py a partir de las
## referencias de Lomi (referencias/meditar/, sin modificar).

const TEXTURA_NUCLEO := "res://assets/meditar/nucleo_base.png"  # diseño base (celda 0 de la hoja)
const TEXTURA_ESTRELLA := "res://assets/meditar/estrella_poses.png"  # 8 poses de la estrella en órbita
const POSES_ESTRELLA := 8  # orden: abajo, abajo-izq, izq, arriba-izq, arriba (detrás), arriba-der, der, abajo-der
const SHADER_TINTE := "res://assets/meditar/nucleo_tinte.gdshader"

## --- Composición (medidas relativas al radio del núcleo en pantalla) ---------------------------
const ORBITA := {
	"radio_x": 1.42,  # ancho de la órbita de las estrellas
	"radio_y": 1.12,  # alto (perspectiva)
	"inclinacion": -0.2,  # radianes
	"velocidad": 0.22,  # radianes por segundo (sentido horario, como las poses)
	"vaiven": 0.05,  # cada estrella se adelanta/atrasa un poco por su cuenta (radianes)
}
const TAM_ESTRELLA := 1.15  # lado de la celda de la estrella respecto al radio del núcleo
## Las poses de la hoja tienen perspectiva: la estrella de los lados y la de detrás se dibujaron más
## pequeñas y tenues (medido con tools/preparar_meditar.py: cruz de 104 px delante, ~75 a los lados y
## 47 detrás; brillo medio 109 delante, 76 arriba-izq y 66 detrás). Lomi quiere todas las estrellas iguales, así que se compensa por pose ([tamaño, brillo]).
const COMPENSAR_POSE := [[1.0, 1.0], [1.0, 1.0], [1.35, 1.2], [1.41, 1.43], [2.21, 1.64], [1.4, 1.1], [1.03, 1.05], [1.0, 1.0]]
## Cuánta perspectiva se conserva (0 = todas las estrellas iguales, 1 = como en la hoja).
const PERSPECTIVA := {"presentacion": 0.2, "fisico": 0.0}
const RESPLANDOR_ESTRELLA := Color(0.55, 0.8, 1.0, 0.3)  # brillo común bajo cada estrella (todas igual de vivas)
## Anillos mágicos de fondo: [radio_x, radio_y, inclinación, velocidad del destello, opacidad]
const ANILLOS := [
	[1.42, 1.12, -0.2, 0.5, 0.55],
	[1.62, 0.78, 0.32, -0.36, 0.4],
	[1.25, 1.36, -0.75, 0.28, 0.3],
]
const COLOR_ANILLO := Color(0.36, 0.62, 0.9)
const COLOR_FONDO := Color(0.008, 0.01, 0.025, 0.93)  # (antiguo velo opaco; ahora se usa VELO_FONDO)
## Cuánto se vela el fondo vivo del árbol en cada pestaña de Meditar (0 = imagen a plena luz, 1 = negro).
const VELO_FONDO := {"inicio": 0.6, "magico": 0.66, "fisico": 0.66, "elementos": 0.0}
## Giro de la energía del núcleo mágico (shader): vueltas por segundo del remolino interior y torsión
## (el centro gira más que el borde, como la espiral de la referencia).
const GIRO_NUCLEO := {"velocidad": 0.035, "torsion": 0.9}
## Conexiones de energía entre las estrellas del núcleo físico (constelación). Pulsos que viajan por ellas.
const CONEXIONES := {"activas": true, "color": Color(0.55, 0.8, 1.0), "opacidad": 0.42, "pulsos_por_seg": 0.45, "ancho": 1.1}
const PARTICULAS := 28
const OPACIDAD_ANILLO_FISICO := 0.2  # en la rama física solo se insinúa la órbita

## Presentación al entrar en Meditar: la composición de la referencia, pero con el núcleo y las estrellas
## REALES del personaje (Lomi 16/12): al empezar, núcleo negro y una estrella. "actual" = según Datos.nucleos;
## un número o "original" fuerzan la composición de la referencia (6 estrellas, colores originales).
const PRESENTACION := {"estrellas": "actual", "tinte": "actual"}

## --- Núcleo mágico ---------------------------------------------------------------------------
## Tinte por color de NucleosDatos.COLORES_MAGICO (misma clave). El shader conserva luces y sombras:
## "fuerza" 0 = colores originales, 1 = tinte completo; "brillo" multiplica el resultado; "halo" es la
## intensidad del resplandor. Un color sin entrada aquí usa el color de NucleosDatos con valores por defecto.
const TINTES := {
	"original": {"color": Color(1, 1, 1), "fuerza": 0.0, "brillo": 1.0, "halo": 0.7},
	"negro": {"color": Color(0.3, 0.18, 0.48), "fuerza": 1.0, "brillo": 0.62, "halo": 0.35},
	"azul": {"color": Color(0.3, 0.5, 1.0), "fuerza": 1.0, "brillo": 1.0, "halo": 0.65},
	"verde": {"color": Color(0.3, 0.9, 0.45), "fuerza": 1.0, "brillo": 1.0, "halo": 0.65},
	"amarillo": {"color": Color(1.0, 0.86, 0.25), "fuerza": 1.0, "brillo": 0.97, "halo": 0.7},
	"rojo": {"color": Color(1.0, 0.3, 0.25), "fuerza": 1.0, "brillo": 1.0, "halo": 0.7},
	"dorado": {"color": Color(1.0, 0.7, 0.15), "fuerza": 1.0, "brillo": 1.0, "halo": 0.8},
	"blanco": {"color": Color(1, 1, 1), "fuerza": 0.0, "brillo": 1.05, "halo": 0.9},
}
## Efecto de cada subetapa (oscuro, medio, claro) sobre el tinte de su color.
const SUBETAPAS := [
	{"brillo": 0.86, "halo": 0.75, "destellos": false},
	{"brillo": 1.0, "halo": 1.0, "destellos": false},
	{"brillo": 1.1, "halo": 1.3, "destellos": true},  # claro: chispas extra alrededor del núcleo
]

## --- Núcleo físico ---------------------------------------------------------------------------
## Estrella de la constelación física (Lomi 14/12: más pequeña y con menos detalle que la del núcleo).
## La dibuja el área visual (docs/REGISTRO_RECURSOS.md, «estrella_constelacion»). Mientras la ruta no exista,
## se usa PROVISIONALMENTE la estrella de la presentación (estrella_poses.png).
const TEXTURA_ESTRELLA_CONSTELACION := "res://assets/meditar/estrella_constelacion.png"
const TAM_ESTRELLA_CONSTELACION := 0.55  # lado respecto al radio del núcleo
## Estrellas visibles por grado (etapa 0 = Primera estrella). Pasado el final, +1 por grado.
const ESTRELLAS_POR_GRADO := [1, 2, 3, 4, 5, 6, 7]


static func tinte_magico(etapa: int) -> Dictionary:
	var colores := NucleosDatos.COLORES_MAGICO
	var subs := NucleosDatos.SUBETAPAS.size()
	var fila: Array = colores[clampi(etapa / subs, 0, colores.size() - 1)]
	var t: Dictionary = TINTES.get(fila[0], {"color": fila[2], "fuerza": 1.0, "brillo": 1.0, "halo": 0.7}).duplicate()
	var s: Dictionary = SUBETAPAS[clampi(etapa % subs, 0, SUBETAPAS.size() - 1)]
	t["brillo"] *= s["brillo"]
	t["halo"] *= s["halo"]
	t["destellos"] = s["destellos"]
	return t


static func tinte_original() -> Dictionary:
	var t: Dictionary = TINTES["original"].duplicate()
	t["destellos"] = false
	return t


static func estrellas_fisico(etapa: int) -> int:
	var lista := ESTRELLAS_POR_GRADO
	if etapa < lista.size():
		return lista[maxi(etapa, 0)]
	return lista[-1] + etapa - (lista.size() - 1)
