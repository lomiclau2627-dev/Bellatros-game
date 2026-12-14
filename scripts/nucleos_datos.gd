class_name NucleosDatos
## Datos de los dos núcleos (Meditar). Solo datos: para añadir mejoras, etapas, recompensas, evoluciones
## o fusiones de afinidad basta con tocar este archivo. La lógica está en scripts/nucleos.gd.
## Las cifras de equilibrio son PROVISIONALES (pendientes de que Lomi las ajuste).

## --- Etapas (lore) ------------------------------------------------------------
## Núcleo mágico: 7 colores con 3 subetapas cada uno (oscuro, medio, claro).
## Lomi (14/12): EVOLUCIONAR es pasar de un color al siguiente (6 evoluciones, cada una con su coste y su
## tirada de ruleta). Las subetapas NO se compran: se pasan solas al desbloquear un porcentaje de las mejoras
## que pide el ciclo del color actual (SUBETAPA_UMBRAL).
const COLORES_MAGICO := [
	["negro", "Negro", Color(0.16, 0.12, 0.22)],
	["azul", "Azul", Color(0.3, 0.5, 1.0)],
	["verde", "Verde", Color(0.3, 0.9, 0.45)],
	["amarillo", "Amarillo", Color(1.0, 0.9, 0.3)],
	["rojo", "Rojo", Color(1.0, 0.3, 0.25)],
	["dorado", "Dorado", Color(1.0, 0.75, 0.2)],
	["blanco", "Blanco", Color(0.97, 0.97, 1.0)],
]
const SUBETAPAS := ["oscuro", "medio", "claro"]
## Fracción de las mejoras del ciclo a partir de la cual se está en cada subetapa (oscuro, medio, claro).
## PROVISIONAL (Lomi dijo «desbloqueas X%»): con 3 mejoras, 1 = medio y 2 = claro; con 10, 4 = medio y 7 = claro.
const SUBETAPA_UMBRAL := [0.0, 1.0 / 3.0, 2.0 / 3.0]
## Núcleo físico: estrellas. El lore define de la 1ª a la 7ª y la 10ª (legendaria); la 8ª y la 9ª no están
## desarrolladas, así que el juego solo deja evolucionar hasta la 7ª. La 10ª queda como dato de lore.
const ESTRELLAS := ["Primera", "Segunda", "Tercera", "Cuarta", "Quinta", "Sexta", "Séptima"]
const ESTRELLA_LEGENDARIA := "Décima estrella (legendaria)"
const LORE := {
	"despertar_magico": "Hacia los cinco años.",
	"nota_estrellas": "Las estrellas indican capacidad global, no garantizan la victoria.",
	# Edades y porcentajes de población del documento original: pendiente de que Lomi los pase.
}

## --- Economía -----------------------------------------------------------------
## EXP necesaria para 1 punto = base + por_etapa * etapa (etapa empieza en 0). Independiente por núcleo.
## Lomi (10/12): llegar a la 7ª estrella debe costar lo mismo que llegar al núcleo blanco. Desde el 14/12 los
## dos tienen 6 evoluciones (colores y estrellas), así que sus ciclos pesan lo mismo.
## tools/prueba_nucleos.gd comprueba que la EXP total de los dos caminos sea equivalente.
const CONVERSION := {
	"magico": {"base": 50, "por_etapa": 55},  # más caro por color: la mejora Comprensión abarata los PM
	"fisico": {"base": 50, "por_etapa": 30},
}
## Mejoras necesarias por ciclo, por núcleo. Nunca baja; pasado el final se repite el último valor.
## El primer ciclo pide 3 en los dos.
const MEJORAS_POR_CICLO := {
	"magico": [3, 10, 13, 16, 18, 20],
	"fisico": [3, 10, 13, 16, 18, 20],
}
## Coste de evolucionar (en PM o PF) = base + por_etapa * etapa.
const COSTE_EVOLUCION := {
	"magico": {"base": 36, "por_etapa": 12},
	"fisico": {"base": 36, "por_etapa": 12},
}
## Bonificación porcentual de cada evolución a los atributos principales del núcleo.
const BONO_EVOLUCION := {
	"magico": {"pct": 0.06, "atributos": ["mana_max", "regen_mana", "dano_magico"]},
	"fisico": {"pct": 0.06, "atributos": ["vida_max", "dano_fisico", "velocidad"]},
}

## --- Atributos ----------------------------------------------------------------
## Cada atributo es un multiplicador (1.0 = sin cambio). "inverso": el bono reduce (coste de maná).
const ATRIBUTOS := {
	"mana_max": {"nucleo": "magico", "nombre": "Maná máximo"},
	"regen_mana": {"nucleo": "magico", "nombre": "Regeneración de maná"},
	"dano_magico": {"nucleo": "magico", "nombre": "Daño mágico"},
	"coste_magico": {"nucleo": "magico", "nombre": "Coste de habilidades mágicas", "inverso": true},
	"exp_magica": {"nucleo": "magico", "nombre": "Experiencia mágica"},
	"vida_max": {"nucleo": "fisico", "nombre": "Salud máxima"},
	"dano_fisico": {"nucleo": "fisico", "nombre": "Daño físico"},
	"fuerza": {"nucleo": "fisico", "nombre": "Fuerza"},
	"velocidad": {"nucleo": "fisico", "nombre": "Velocidad"},
	"agilidad": {"nucleo": "fisico", "nombre": "Agilidad"},
	"estamina": {"nucleo": "fisico", "nombre": "Estamina"},  # PROVISIONAL: el juego aún no tiene estamina
}

## --- Catálogo de mejoras (ampliable) -------------------------------------------
## valor = bono por nivel; max = niveles; coste = puntos por nivel (+ sube con el nivel); etapa = etapa mínima.
const MEJORAS := [
	{"id": "caudal", "nucleo": "magico", "nombre": "Caudal de maná", "atributo": "mana_max", "valor": 0.08, "max": 30, "coste": 2, "etapa": 0},
	{"id": "respiracion", "nucleo": "magico", "nombre": "Respiración del maná", "atributo": "regen_mana", "valor": 0.10, "max": 30, "coste": 2, "etapa": 0},
	{"id": "canalizar", "nucleo": "magico", "nombre": "Canalización", "atributo": "dano_magico", "valor": 0.06, "max": 30, "coste": 3, "etapa": 0},
	{"id": "economia", "nucleo": "magico", "nombre": "Economía del maná", "atributo": "coste_magico", "valor": 0.05, "max": 30, "coste": 3, "etapa": 1},
	{"id": "comprension", "nucleo": "magico", "nombre": "Comprensión", "atributo": "exp_magica", "valor": 0.08, "max": 30, "coste": 2, "etapa": 1},
	{"id": "vitalidad", "nucleo": "fisico", "nombre": "Vitalidad", "atributo": "vida_max", "valor": 0.08, "max": 30, "coste": 2, "etapa": 0},
	{"id": "golpe", "nucleo": "fisico", "nombre": "Golpe firme", "atributo": "dano_fisico", "valor": 0.06, "max": 30, "coste": 3, "etapa": 0},
	{"id": "musculo", "nucleo": "fisico", "nombre": "Fuerza bruta", "atributo": "fuerza", "valor": 0.05, "max": 30, "coste": 2, "etapa": 0},
	{"id": "zancada", "nucleo": "fisico", "nombre": "Zancada", "atributo": "velocidad", "valor": 0.04, "max": 30, "coste": 2, "etapa": 1},
	{"id": "reflejos", "nucleo": "fisico", "nombre": "Reflejos", "atributo": "agilidad", "valor": 0.05, "max": 30, "coste": 2, "etapa": 1},
	{"id": "aguante", "nucleo": "fisico", "nombre": "Aguante", "atributo": "estamina", "valor": 0.08, "max": 30, "coste": 2, "etapa": 1},
	# PROVISIONALES (Claude, 14/12): cada color del núcleo mágico (etapa = colores alcanzados) y cada estrella abre una mejora más fuerte y más
	# cara. Nombres y cifras pendientes de Lomi; se añaden más con otra línea igual.
	{"id": "flujo_sereno", "nucleo": "magico", "nombre": "Flujo sereno", "atributo": "regen_mana", "valor": 0.14, "max": 20, "coste": 4, "etapa": 2},
	{"id": "corazon_mana", "nucleo": "magico", "nombre": "Corazón del maná", "atributo": "mana_max", "valor": 0.14, "max": 20, "coste": 5, "etapa": 3},
	{"id": "voluntad", "nucleo": "magico", "nombre": "Voluntad afilada", "atributo": "dano_magico", "valor": 0.10, "max": 20, "coste": 6, "etapa": 4},
	{"id": "ahorro_sabio", "nucleo": "magico", "nombre": "Ahorro del sabio", "atributo": "coste_magico", "valor": 0.04, "max": 10, "coste": 7, "etapa": 5},
	{"id": "mente_clara", "nucleo": "magico", "nombre": "Mente clara", "atributo": "exp_magica", "valor": 0.12, "max": 20, "coste": 7, "etapa": 6},
	{"id": "piel_curtida", "nucleo": "fisico", "nombre": "Piel curtida", "atributo": "vida_max", "valor": 0.14, "max": 20, "coste": 5, "etapa": 2},
	{"id": "brazo_hierro", "nucleo": "fisico", "nombre": "Brazo de hierro", "atributo": "fuerza", "valor": 0.09, "max": 20, "coste": 6, "etapa": 3},
	{"id": "paso_viento", "nucleo": "fisico", "nombre": "Paso del viento", "atributo": "velocidad", "valor": 0.06, "max": 20, "coste": 6, "etapa": 4},
	{"id": "instinto", "nucleo": "fisico", "nombre": "Instinto de cazador", "atributo": "agilidad", "valor": 0.09, "max": 20, "coste": 7, "etapa": 5},
	{"id": "fondo_inagotable", "nucleo": "fisico", "nombre": "Fondo inagotable", "atributo": "estamina", "valor": 0.14, "max": 20, "coste": 7, "etapa": 6},
]

## --- Recompensas especiales (misiones, objetos, NPC, rituales) -----------------
## Se conceden con Nucleos.conceder_recompensa(id). Claves: exp, pm, pf, afinidad.
const RECOMPENSAS := {
	"libro_comprension": {"nombre": "Libro de comprensión mágica", "pm": 1},
	"maestro_entrenamiento": {"nombre": "Método de entrenamiento de un maestro", "pf": 2},
	"ritual_menor": {"nombre": "Ritual del claro", "pm": 2},
	"entrenamiento": {"nombre": "Entrenamiento", "exp": 25},
}

## --- Árbol elemental ------------------------------------------------------------
## Repetir una afinidad que ya tienes la evoluciona. Confirmado por Lomi: Fuego -> Rayo.
## Lomi confirmó (10/12): Agua -> Curación, Viento -> Sonido, Tierra -> Metal.
const EVOLUCION_ELEMENTO := {"fuego": "rayo", "agua": "curacion", "viento": "sonido", "tierra": "metal"}
## Tener las dos afinidades desbloquea la fusión. Confirmado: Agua + Fuego -> Vapor.
const FUSIONES := [
	{"de": ["agua", "fuego"], "da": "vapor"},
	{"de": ["fuego", "tierra"], "da": "magma"},
	{"de": ["tierra", "viento"], "da": "gravedad"},
	{"de": ["agua", "viento"], "da": "hielo"},
]

## --- Ruleta de afinidad (una tirada por evolución del núcleo mágico) ------------
## Porcentajes [nada, básica, evolucionada o fusión, especial] por color del núcleo mágico.
## Negro y Blanco vienen del documento; los intermedios están en null y se interpolan en línea recta
## hasta que Lomi dé los suyos (basta con cambiar null por [a, b, c, d]).
const RULETA := {
	"negro": [75.0, 17.0, 7.0, 1.0],  # confirmado por Lomi (10/12)
	"azul": null, "verde": null, "amarillo": null, "rojo": null, "dorado": null,
	"blanco": [1.0, 75.0, 18.0, 6.0],
}
const CATEGORIAS_RULETA := ["Nada", "Básica", "Evolucionada o fusión", "Especial"]
