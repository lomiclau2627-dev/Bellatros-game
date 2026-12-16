class_name HabilidadesDatos
## Datos de la creación de habilidades (Iluminación). Solo datos: para añadir formas, armas, efectos,
## técnicas exclusivas o cambiar costes basta con tocar este archivo. La lógica está en scripts/habilidades.gd.
## Las cifras de equilibrio son PROVISIONALES (pendientes de que Lomi las ajuste).

const NATURALEZAS := ["magica", "fisica"]
const NOMBRE_NATURALEZA := {"magica": "Mágica", "fisica": "Física"}
## Las habilidades físicas usan el mismo sistema de ranuras que las mágicas bajo la postura "fisico"
## (se elige con el botón de cambiar elemento). No son un elemento: no hay híbridas.
const POSTURA_FISICA := "fisico"

## Piezas que puede usar cada naturaleza. Son las formas que el juego ya sabe ejecutar (scripts/magia.gd).
const FORMAS := {
	"magica": ["proyectil", "arma_conjurada", "zona", "muro", "cortina", "oleada", "embestida"],
	"fisica": ["arma_conjurada", "embestida", "oleada", "proyectil"],
}
## Qué significa cada forma para la IA y para la vista previa.
const DESCRIPCION_FORMA := {
	"magica": {
		"proyectil": "algo que se lanza y vuela (bolas, saetas, pájaros, cuchillas)",
		"arma_conjurada": "armas o garras del elemento para pegar en los combos durante un tiempo",
		"zona": "área que daña durante un tiempo (pilar, tornado, lluvia, explosión)",
		"muro": "barrera o escudo que bloquea y daña al tocarlo",
		"cortina": "brazos en alto y cortina gigante del elemento delante",
		"oleada": "agachado, el elemento se expande a ras de suelo a los dos lados",
		"embestida": "se lanza hacia delante envuelto en el elemento (espirales, cargas)",
	},
	"fisica": {
		"arma_conjurada": "técnica de arma: empuña un arma de acero durante un tiempo y cambia los combos",
		"embestida": "carga o estocada a toda velocidad que golpea lo que atraviesa",
		"oleada": "golpe al suelo cuya onda de choque sale a los dos lados",
		"proyectil": "onda de corte o arma arrojada que vuela hacia delante",
	},
}
const EFECTOS := {
	"magica": ["quemadura", "empuje", "perforar", "congelar", "aturdir", "atraer", "curar", "ninguno"],
	"fisica": ["empuje", "perforar", "aturdir", "ninguno"],
}
const ARMAS := ["daga", "espada", "lanza", "hacha", "ninguna"]
## Animaciones del héroe que usa cada forma (para la vista previa y el catálogo que ve la IA).
const ANIMACION_FORMA := {
	"proyectil": "tecnica", "arma_conjurada": "tecnica", "zona": "tecnica", "muro": "tecnica",
	"cortina": "tec_cortina", "oleada": "tec_oleada", "embestida": "tec_embestida",
}

## --- Costes (PROVISIONALES) ---------------------------------------------------------
## Crear: PM o PF = base + puntos de poder / divisor (redondeo arriba).
const COSTE_CREAR := {"base": 1, "divisor": 5}
## Modificar: nunca gratis. base + subida de poder / divisor + por cada pieza cambiada (forma, arma, efecto, elemento).
const COSTE_MODIFICAR := {"base": 1, "divisor": 4, "por_pieza": 1}
## Tope de poder: el mágico crece con el nivel del elemento y la etapa del núcleo; el físico con las estrellas.
const TOPE := {"base": 7, "por_nivel": 3, "por_etapa_magica": 1, "por_estrella": 3}
## Uso en combate: las físicas gastan estamina en vez de maná (mismo cálculo que el maná, por este factor).
const FACTOR_ESTAMINA := 0.8
## Comparación de potencia: por debajo de "debil" o por encima de "fuerte" respecto a la media de referencia.
const UMBRAL := {"debil": 0.75, "fuerte": 1.3}

## --- Técnicas exclusivas ---------------------------------------------------------
## Solo se consiguen por acontecimientos del mundo (maestros, libros, rituales, misiones, descubrimientos).
## El creador no puede producirlas: tienen piezas o valores por encima de sus límites ("exclusiva": true).
## Se conceden con Datos.nucleos.conceder({"tecnica": id}) o Habilidades.conceder_exclusiva(id).
const EXCLUSIVAS := {
	"puno_del_maestro": {
		"origen": "Maestro", "nombre": "Puño del maestro errante", "naturaleza": "fisica", "ranura": "lado",
		"forma": "embestida", "arma": "ninguna", "potencia": 6, "cantidad": 1, "tamano": 2, "velocidad": 3, "duracion": 2,
		"efecto": "aturdir", "descripcion": "El maestro te enseñó a concentrar todo el cuerpo en un solo golpe.",
	},
	"llama_del_libro": {
		"origen": "Libro", "nombre": "Llama del códice rojo", "naturaleza": "magica", "elemento": "fuego", "ranura": "arriba",
		"forma": "cortina", "arma": "ninguna", "potencia": 6, "cantidad": 2, "tamano": 3, "velocidad": 2, "duracion": 4,
		"efecto": "quemadura", "descripcion": "Un hechizo antiguo escrito en un libro que ardía sin consumirse.",
	},
	"ritual_estrellas": {
		"origen": "Ritual", "nombre": "Ritual de las siete estrellas", "naturaleza": "magica", "elemento": "cosmico", "ranura": "abajo",
		"forma": "zona", "arma": "ninguna", "potencia": 6, "cantidad": 3, "tamano": 3, "velocidad": 2, "duracion": 6,
		"efecto": "perforar", "descripcion": "Solo se aprende completando el ritual bajo el cielo del Orio.",
	},
}
## Recompensas de técnica para misiones, NPC y objetos (se suman a NucleosDatos.RECOMPENSAS al conceder).
const RECOMPENSAS_TECNICA := {
	"maestro_puno": {"nombre": "Enseñanza del maestro errante", "tecnica": "puno_del_maestro"},
	"codice_rojo": {"nombre": "Códice rojo", "tecnica": "llama_del_libro"},
	"ritual_orio": {"nombre": "Ritual de las siete estrellas", "tecnica": "ritual_estrellas"},
}

## --- Técnicas de afinidad (Fase 1, apartado 10) -------------------------------------------
## Cada afinidad abre su propio juego de técnicas extra: dos personajes con el mismo núcleo pueden tener
## técnicas distintas según sus afinidades. Se aprenden en la Iluminación (lista «De tu afinidad») pagando PM
## como una creada, pasan por la misma validación, vista previa y zona de entrenamiento, y luego se pueden
## modificar. Para añadir más basta con meter entradas aquí (varias por elemento si se quiere).
## Diseños y cifras PROVISIONALES, pendientes de Lomi.
const DE_AFINIDAD := {
	"fuego": [{"id": "garras_fuego", "nombre": "Garras ígneas", "ranura": "lado", "forma": "arma_conjurada", "arma": "daga",
		"potencia": 3, "cantidad": 1, "tamano": 1, "velocidad": 2, "duracion": 6, "efecto": "quemadura",
		"descripcion": "Garras de fuego en las manos para los combos."}],
	"agua": [{"id": "ave_agua", "nombre": "Garza de agua", "ranura": "neutro", "forma": "proyectil", "arma": "ninguna",
		"potencia": 2, "cantidad": 2, "tamano": 2, "velocidad": 2, "duracion": 4, "efecto": "empuje",
		"descripcion": "Dos aves de agua que vuelan contra el enemigo."}],
	"viento": [{"id": "espiral_viento", "nombre": "Espiral del vendaval", "ranura": "lado", "forma": "embestida", "arma": "ninguna",
		"potencia": 2, "cantidad": 1, "tamano": 2, "velocidad": 3, "duracion": 2, "efecto": "empuje",
		"descripcion": "Te envuelves en una espiral de viento y atraviesas la línea enemiga."}],
	"tierra": [{"id": "muralla_tierra", "nombre": "Muralla de roca", "ranura": "arriba", "forma": "muro", "arma": "ninguna",
		"potencia": 2, "cantidad": 1, "tamano": 3, "velocidad": 1, "duracion": 6, "efecto": "empuje",
		"descripcion": "Un muro de roca que frena y golpea a quien lo toca."}],
	"rayo": [{"id": "lanza_rayo", "nombre": "Lanza del trueno", "ranura": "neutro", "forma": "proyectil", "arma": "ninguna",
		"potencia": 3, "cantidad": 1, "tamano": 1, "velocidad": 3, "duracion": 2, "efecto": "aturdir",
		"descripcion": "Un rayo recto y rapidísimo que aturde."}],
	"curacion": [{"id": "circulo_vital", "nombre": "Círculo vital", "ranura": "abajo", "forma": "zona", "arma": "ninguna",
		"potencia": 1, "cantidad": 1, "tamano": 3, "velocidad": 1, "duracion": 6, "efecto": "curar",
		"descripcion": "Un círculo de luz verde bajo tus pies que cura mientras dura."}],
	"sonido": [{"id": "grito_eco", "nombre": "Eco atronador", "ranura": "abajo", "forma": "oleada", "arma": "ninguna",
		"potencia": 2, "cantidad": 2, "tamano": 2, "velocidad": 2, "duracion": 2, "efecto": "aturdir",
		"descripcion": "Un grito que sale en ondas a los dos lados."}],
	"metal": [{"id": "hojas_metal", "nombre": "Lluvia de hojas", "ranura": "neutro", "forma": "proyectil", "arma": "ninguna",
		"potencia": 2, "cantidad": 3, "tamano": 1, "velocidad": 2, "duracion": 2, "efecto": "perforar",
		"descripcion": "Tres cuchillas de metal que atraviesan."}],
	"vapor": [{"id": "niebla_vapor", "nombre": "Niebla hirviente", "ranura": "abajo", "forma": "zona", "arma": "ninguna",
		"potencia": 2, "cantidad": 1, "tamano": 3, "velocidad": 1, "duracion": 4, "efecto": "quemadura",
		"descripcion": "Una nube de vapor que escalda a quien entra."}],
	"magma": [{"id": "puno_magma", "nombre": "Puño de magma", "ranura": "lado", "forma": "embestida", "arma": "ninguna",
		"potencia": 3, "cantidad": 1, "tamano": 2, "velocidad": 2, "duracion": 2, "efecto": "quemadura",
		"descripcion": "Una embestida envuelta en roca fundida."}],
	"gravedad": [{"id": "pozo_gravedad", "nombre": "Pozo gravitatorio", "ranura": "arriba", "forma": "zona", "arma": "ninguna",
		"potencia": 2, "cantidad": 1, "tamano": 2, "velocidad": 1, "duracion": 6, "efecto": "atraer",
		"descripcion": "Un punto que atrae a los enemigos y los aplasta."}],
	"hielo": [{"id": "lanzas_hielo", "nombre": "Carámbanos", "ranura": "arriba", "forma": "cortina", "arma": "ninguna",
		"potencia": 2, "cantidad": 2, "tamano": 2, "velocidad": 1, "duracion": 4, "efecto": "congelar",
		"descripcion": "Una cortina de carámbanos que congela."}],
	"luz": [{"id": "saeta_luz", "nombre": "Saeta del alba", "ranura": "neutro", "forma": "proyectil", "arma": "ninguna",
		"potencia": 3, "cantidad": 1, "tamano": 1, "velocidad": 3, "duracion": 2, "efecto": "perforar",
		"descripcion": "Una saeta de luz que atraviesa a todos."}],
	"oscuridad": [{"id": "hoja_sombra", "nombre": "Hoja de sombra", "ranura": "lado", "forma": "arma_conjurada", "arma": "espada",
		"potencia": 3, "cantidad": 1, "tamano": 2, "velocidad": 2, "duracion": 4, "efecto": "atraer",
		"descripcion": "Una espada de sombra que arrastra al enemigo hacia ti."}],
	"cosmico": [{"id": "lluvia_estelar", "nombre": "Lluvia estelar", "ranura": "arriba", "forma": "zona", "arma": "ninguna",
		"potencia": 2, "cantidad": 2, "tamano": 2, "velocidad": 1, "duracion": 4, "efecto": "perforar",
		"descripcion": "Pequeñas estrellas caen sobre la zona."}],
}
