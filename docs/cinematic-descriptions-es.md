# Spanish cinematic audio description script

[Documentation index](index.md)

Script for es_ES, written on 2026-12-29. The mod plays it with a synthetic voice in all 15 movies when the spoken language is Spanish. See [cinematics](cinematics.md#spanish-descriptions) for the audio files and how to rebuild them.

## How it was made

- The source is the shipped English description. Subtracting the installed original English voice tracks from the mod's versions isolated the describer, and local Whisper large-v3 transcribed it. The Black Death and War Machine movies were transcribed from their full soundtrack.
- Lines are adapted, not literal, so that they fit. Each one has a start time and the latest time by which it must end, measured from the start of the movie.
- The windows avoid the speech measured in the Spanish voice tracks, whose pauses differ from the English ones. Several starts therefore differ from the English description.
- Battle shouts in the base intro after 1:00 and in the Rise and Fall intro at about 1:20 were not counted as speech. The mix lowers them under the description, as the English base intro does.
- The voice is “David Martin 2” from the ElevenLabs library (`y6WtESLj18d0diFRruBs`), model `eleven_v4`, chosen by the user. All 128 lines fit their windows. Six were sped up, by 4 percent at most.
- Read “VI” as “seis” and “Saturno V” as “Saturno cinco”.

## To review

- The opening words of the diplomatic victory are unclear in the English audio. Whisper heard “Ham's Reach”; “Hands reach” is the likely reading, translated as “Manos tendidas”.
- The user approved the stereo mixes. Playback in the game is pending.
- The pictures have not been watched. Starts moved away from the English timing, mainly in the victory and defeat movies, need checking against the video.

## Script

Times are minutes and seconds: start, then latest end.

### Introducción del juego base (`civ6_cinematic`)

- 0:00.50 a 0:06.80: Bajo un cielo estrellado, la luna llena se alza sobre el mar y riela en las olas.
- 0:07.30 a 0:14.60: Unos faroles se mecen en el camarote de un barco. Un hombre barbudo de túnica azul estudia una carta náutica.
- 0:15.10 a 0:19.80: Con una regla, traza un rumbo más allá de la costa de Córcega.
- 0:20.20 a 0:22.80: Entra una mujer joven.
- 0:32.15 a 0:33.30: Ella sonríe.
- 0:36.00 a 0:38.40: Las llamas barren la pantalla.
- 0:38.60 a 0:44.00: Ahora, con túnica griega, el hombre porta una antorcha encendida al amanecer.
- 0:44.30 a 0:50.40: Camina por el brazo de bronce del Coloso de Rodas, sobre un puerto antiguo.
- 0:50.70 a 0:55.60: Prende el cuenco de aceite que sostiene la estatua y brota el fuego.
- 0:55.90 a 0:58.20: El fuego se funde con la noche.
- 0:58.40 a 1:04.20: Ahora, con turbante rojo, el hombre guía un camello al pie de la Gran Muralla china.
- 1:04.40 a 1:10.00: Cruza un mercado chino lleno de farolillos bajo los fuegos artificiales.
- 1:10.20 a 1:14.10: Un destello se convierte en una ráfaga de nieve en un bosque.
- 1:14.20 a 1:18.60: Ahora es un húsar alado polaco y galopa hacia la batalla.
- 1:18.70 a 1:24.60: Unos soldados corren junto a él. Lleva armadura, piel de leopardo y alas de plumas.
- 1:24.80 a 1:29.50: Los cañonazos estallan en la nieve. Él baja la lanza y carga.
- 1:29.60 a 1:35.50: La nieve se disipa: un acantilado y, enfrente, los acantilados blancos de Dover.
- 1:35.60 a 1:39.50: Con gorra y gafas, el hombre va tumbado en el Wright Flyer.
- 1:39.70 a 1:44.70: El avión traquetea por un raíl. A su lado corre un hombre con bombín.
- 1:44.90 a 1:47.30: El avión cae por el acantilado.
- 1:47.40 a 1:52.90: En su lugar, un Spitfire ruge hacia un cielo de bombarderos y fuego antiaéreo.
- 1:53.10 a 1:58.90: En la cabina, con casco de cuero, el hombre persigue y ametralla un bombardero alemán.
- 1:59.10 a 2:02.80: Las balas rompen su cabina y el bombardero explota.
- 2:02.90 a 2:05.90: Lleva una foto de la mujer entre los mandos.
- 2:06.00 a 2:11.00: Los mandos se funden en pantallas de una nave, con la foto del hombre.
- 2:11.30 a 2:15.80: La mujer, con traje espacial, sonríe y se baja la visera.
- 2:16.00 a 2:19.70: Rugen los cinco motores del Saturno V.
- 2:19.90 a 2:25.20: El cohete se eleva desde Cabo Cañaveral sobre una columna de fuego y humo.
- 2:25.50 a 2:29.20: En la cápsula que vibra, la mujer alza la vista.
- 2:29.40 a 2:34.60: Sobre la Norteamérica nocturna, la cápsula se separa y enciende los propulsores.
- 2:34.70 a 2:38.50: La Tierra es ahora un globo de piedra a hombros de Atlas.
- 2:38.70 a 2:46.00: Título: Sid Meier's Civilization VI.

### Introducción del tutorial (`TUT_INTRO`)

- 0:00.30 a 0:03.90: Una tormenta de arena pintada envuelve las dunas.
- 0:10.05 a 0:11.40: Aparecen nómadas.
- 0:17.30 a 0:19.80: Un frondoso valle fluvial.
- 0:21.95 a 0:24.20: Avanzan guerreros con garrotes.
- 0:28.45 a 0:29.20: Una ciudad.
- 0:30.95 a 0:34.70: La ciudad cae en ruinas. Aparece un ejército.
- 0:36.70 a 0:38.70: El ejército se desvanece.
- 0:41.60 a 0:48.00: Los nómadas contemplan el valle verde y vacío.

### Final del tutorial (`TUT_OUTRO`)

- 0:00.20 a 0:02.95: Un palacio de cúpula dorada arde asediado.
- 0:06.80 a 0:08.20: Cargan los hoplitas.
- 0:14.85 a 0:18.40: Un templo soleado se alza entre estatuas de faraones.
- 0:25.20 a 0:29.55: Se reúne una multitud. En Florencia, un hombre predica.
- 0:33.90 a 0:36.25: Una colina verde bajo las nubes.
- 0:40.30 a 0:43.20: Pasa el Wright Flyer y luego se ve la Tierra.
- 0:46.95 a 0:48.95: Un cohete suelta su propulsor.
- 0:49.10 a 0:50.55: Todo se llena de luz.

### Victoria cultural (`Culture`)

- 0:04.20 a 0:06.60: Los Jardines Colgantes de Babilonia.
- 0:10.90 a 0:14.10: Unos arqueólogos excavan un pozo en el desierto.
- 0:18.60 a 0:20.85: Un cuadro se vuelve Yosemite.

### Derrota (`Defeat`)

- 0:00.30 a 0:04.70: Rascacielos destrozados sobre una ciudad en ruinas, entre la bruma.
- 0:20.50 a 0:23.20: En lo alto, unas aves vuelan en círculo.

### Victoria por dominación (`Domination`)

- 0:03.90 a 0:07.85: Un samurái se bate con un romano. Marchan casacas rojas.
- 0:10.00 a 0:14.90: En un bosque, tras unos sacos terreros, un soldado dispara una ametralladora.
- 0:15.10 a 0:18.20: Una ciudad de rascacielos en un valle montañoso.
- 0:20.35 a 0:22.95: Un hongo nuclear se alza sobre los pinos.
- 0:28.05 a 0:32.00: Un líder saluda en limusina; desfilan tanques y tropas.

### Victoria religiosa (`Religion`)

- 0:20.10 a 0:28.50: Bajo las nubes, una estrella brillante estalla sobre una ciudad de templos, pirámides, cúpulas y pagodas.

### Victoria científica (`Science`)

- 0:10.80 a 0:12.90: Una nave con anillos deja la Tierra.
- 0:16.40 a 0:18.20: Orbita Marte.
- 0:23.60 a 0:26.10: Una colonia marciana.
- 0:27.10 a 0:32.00: Un vehículo de exploración pasa ante unos hábitats blancos.

### Victoria por puntuación (`Time`)

- 0:15.90 a 0:22.30: Con el paso de los siglos, unas chozas de paja se han convertido en una ciudad moderna.

### Victoria diplomática (`XP2Victory_Diplomatic`)

- 0:00.10 a 0:01.55: Manos tendidas.
- 0:19.40 a 0:21.00: Ayuda en paracaídas.
- 0:31.00 a 0:36.40: Un cohete se eleva tras el futurista edificio del Congreso Mundial.

### Derrota climática (`GranColombia_Maya_DefeatClimate`)

- 0:00.10 a 0:01.95: Una ciudad en ruinas.
- 0:11.30 a 0:14.80: Torres en ruinas y coches oxidados entre bruma naranja.

### Victoria en Peste negra (`XP2Victory_BlackDeath`)

- 0:00.20 a 0:06.40: En un boceto sepia, unas vacas pastan en un prado cercado junto a un granero de madera.
- 0:06.60 a 0:14.50: Tras las colinas, el sol asoma entre las nubes sobre una ciudad amurallada con una alta aguja.

### Victoria en Máquina de guerra (`XP2Victory_WarMachine`)

- 0:00.20 a 0:07.30: En un boceto sepia, soldados con gorra de plato ante el Arco del Triunfo de París.
- 0:07.60 a 0:14.50: Cae confeti. Un soldado alza la mano hacia el arco resplandeciente y otros lo imitan.

### Introducción de Rise and Fall (`Expansion1Intro`)

- 0:00.60 a 0:05.90: A la luz de una vela, una joven de larga trenza morena lee una carta.
- 0:21.40 a 0:23.80: Sale a la luz cegadora del sol.
- 0:27.20 a 0:29.55: Un hombre barbudo arrastra piedras.
- 0:32.70 a 0:36.80: Un bloque de piedra baja y se alza la puerta de un anfiteatro.
- 0:41.20 a 0:46.70: En el Coliseo abarrotado, la joven observa al barbudo, ahora gladiador.
- 0:51.00 a 0:55.50: Un gladiador enmascarado lo derriba, pero él se levanta y ataca.
- 0:55.75 a 0:58.90: Su golpe da paso a un trabuquete que lanza fuego.
- 0:59.05 a 1:03.90: Ahora emperatriz de China, la joven ve pasar bolas de fuego en lo alto.
- 1:06.65 a 1:09.40: El fuego estalla entre jinetes a la carga.
- 1:12.40 a 1:18.30: Ahora es arquera mongola a caballo: dispara a un soldado y salva al barbudo.
- 1:18.50 a 1:20.15: Él ataca una torre.
- 1:25.30 a 1:28.10: Caen flechas en llamas.
- 1:30.70 a 1:36.50: La torre explota y su fuego se convierte en un brasero en una oscura calle empedrada.
- 1:36.70 a 1:43.40: Más allá de un médico de la peste con máscara de pico, la joven halla muerto al barbudo.
- 1:48.60 a 1:53.35: Llorando, coge el pergamino del muerto, junto a un astrolabio de latón.
- 1:57.60 a 2:04.10: En una tormenta, un rayo alcanza el mástil de un barco, que se escora entre olas enormes.
- 2:04.30 a 2:07.35: El barco llega a aguas soleadas y en calma.
- 2:14.90 a 2:23.10: Con una cofia, tira de una cuerda en la corona de la Estatua de la Libertad. La bandera francesa cae y descubre su rostro.
- 2:24.80 a 2:27.40: En un sótano, un hombre espera.
- 2:35.30 a 2:37.80: Ella empuña un subfusil.
- 2:38.00 a 2:45.50: Ahora con chaqueta vaquera, golpea con un mazo el Muro de Berlín, lleno de grafitis, ante una multitud con cámaras.
- 2:46.80 a 2:49.90: Al sol, la joven lee y sonríe.
- 2:51.10 a 2:56.20: Una mano deja la carta en un atril, en un gran salón.
- 2:56.40 a 3:01.80: Ya canosa, ella ocupa el estrado y el público se pone en pie.
- 3:02.00 a 3:06.20: Sobre ella, la cúpula está pintada con escenas de la historia.
- 3:06.35 a 3:09.30: Se vuelve un grabado sepia del globo terráqueo.
- 3:09.50 a 3:17.00: Título: Sid Meier's Civilization VI: Rise and Fall.

### Introducción de Gathering Storm (`XP2_Opening`)

- 0:00.50 a 0:05.25: Tres exploradores con parkas rojas, sobre el hielo, ante un glaciar.
- 0:09.30 a 0:11.25: El glaciar se desmorona.
- 0:14.00 a 0:16.20: El hielo cede bajo sus pies.
- 0:16.40 a 0:21.20: Un barbudo resbala hacia atrás, arañando la nieve.
- 0:21.40 a 0:24.50: Una mujer habla desde un estrado.
- 0:31.45 a 0:34.75: Un fresco del techo se vuelve un busto de piedra.
- 0:39.30 a 0:43.45: En Pompeya, la tierra tiembla y a un niño se le caen las manzanas.
- 0:43.60 a 0:45.15: Estalla el Vesubio.
- 0:48.65 a 0:51.35: La ceniza engulle a la multitud que huye.
- 0:54.20 a 0:56.85: Se agrieta la cúpula de una catedral.
- 0:59.60 a 1:05.90: Un obispo de barba blanca sale a la noche mientras un terremoto derriba las torres.
- 1:06.10 a 1:08.50: Una torre se le viene encima.
- 1:12.75 a 1:15.30: Un campesino inca labra unas terrazas.
- 1:18.60 a 1:22.80: Cultiva una terraza sobre Machu Picchu, en los Andes brumosos.
- 1:23.10 a 1:25.70: La selva reemplaza al maíz.
- 1:28.10 a 1:30.50: Los conquistadores talan la selva.
- 1:30.60 a 1:33.00: Un tronco caído se convierte en canoa.
- 1:36.90 a 1:40.95: En el mar, un navegante maorí tatuado se protege los ojos.
- 1:42.90 a 1:44.60: Aparece Nueva Zelanda.
- 1:44.80 a 1:47.25: La espuma se vuelve el humo de un barco.
- 1:49.25 a 1:52.95: En el canal de Panamá, la multitud saluda entre confeti.
- 1:53.05 a 1:55.75: Una serpentina amarilla se vuelve huracán.
- 1:58.20 a 2:00.90: Palmeras dobladas sobre un pueblo inundado.
- 2:01.00 a 2:04.85: Un chispazo eléctrico da paso a un ocaso con aerogeneradores.
- 2:11.00 a 2:15.15: En las noticias, en directo, una barrera marina frena las olas.
- 2:21.00 a 2:22.65: Sonríe una niña.
- 2:35.80 a 2:42.20: Gente de todo el mundo, en la proa de un barco, contempla una ciudad resplandeciente.
- 2:42.50 a 2:48.40: Título: Sid Meier's Civilization VI: Gathering Storm.
