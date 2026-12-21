import SwiftUI
import Combine
import AVFoundation

// MARK: - MOTOR DE VOZ (NARRADOR DRAMÁTICO)
@MainActor
class NarradorVoz: ObservableObject {
    private let sintetizador = AVSpeechSynthesizer()
    @Published var vozActiva = true
    
    func leer(_ texto: String, esCastigo: Bool = false) {
        guard vozActiva else { return }
        sintetizador.stopSpeaking(at: .immediate)
        
        let textoLimpio = texto.replacingOccurrences(of: "🔥", with: "")
        let utterance = AVSpeechUtterance(string: textoLimpio)
        utterance.voice = AVSpeechSynthesisVoice(language: "es-ES")
        
        if esCastigo {
            utterance.pitchMultiplier = 0.85
            utterance.rate = 0.48
        } else {
            utterance.pitchMultiplier = 1.05
            utterance.rate = 0.50
        }
        utterance.volume = 1.0
        
        sintetizador.speak(utterance)
    }
    
    func callar() {
        sintetizador.stopSpeaking(at: .immediate)
    }
}

// MARK: - MODELO Y MOTOR DEL JUEGO
struct Jugador: Identifiable, Hashable {
    let id = UUID()
    let nombre: String
    let colorAvatar: Color
    var rajadas: Int = 0
    
    var inicial: String {
        String(nombre.prefix(1)).uppercased()
    }
}

@MainActor
class MotorSinFiltro: ObservableObject {
    @Published var jugadores: [Jugador] = []
    
    private var indicesPreguntasUsadas: Set<Int> = []
    private var indicesRetosUsados: Set<Int> = []
    
    private let coloresDisponibles: [Color] = [
        .pink, .orange, .purple, .blue, .mint, .indigo, .red, .teal
    ]
    
    // 45 PREGUNTAS SÚPER INCÓMODAS Y SIN FILTRO
    let bancoPreguntas = [
        "{J1}, sé 100 % honesto: ¿a quién de esta sala te liarías si no hubiera ninguna consecuencia ni nadie se enterara?",
        "{J1}, ordena de mayor a menor atractivo físico a todos los que están en esta habitación. Si dudas o te niegas, te rajas.",
        "{J1}, ¿cuál es el secreto más turbio que sabes de alguien de este grupo y que nunca has contado?",
        "{J1}, mira fijamente a {J2} y dile qué es lo que más rabia te da de su forma de ser. Sin suavizarlo.",
        "{J1}, enseña ahora mismo los últimos 3 chats que tienes abiertos en WhatsApp o Instagram, o dale a Me rajo.",
        "{J1}, ¿alguna vez te ha atraído la pareja o el ex de alguien que está en esta habitación? Di quién.",
        "{J1}, si tuvieras que eliminar para siempre de tu vida a {J2} o volver con tu ex más tóxico, ¿qué eliges y por qué?",
        "{J1}, confiesa cuál ha sido tu momento más arrastrado o patético intentando ligar con alguien que pasaba de ti.",
        "{J1}, ¿qué es lo más falso que has hecho o dicho fingiendo que alguien de aquí te caía bien?",
        "{J1}, abre la lupa de Instagram y enseña tus búsquedas recientes sin borrar nada, o pulsa Me rajo.",
        "{J1}, ¿quién de esta habitación crees que tiene peor gusto para elegir pareja y por qué?",
        "{J1}, si pudieras leer los mensajes privados de una sola persona de esta sala durante 5 minutos, ¿a quién elegirías?",
        "{J1}, ¿alguna vez has cotilleado el móvil de tu pareja o de un amigo sin que lo supiera? Cuenta qué encontraste.",
        "{J1}, ¿cuál es la mentira más gorda que le has contado a alguien de aquí mirando a los ojos?",
        "{J1}, si todos aquí tuvieran que apostar quién va a acabar peor en la vida por sus malas decisiones, ¿a quién votarías y por qué?",
        "{J1}, confiesa cuál ha sido tu mayor fracaso en la cama o en una cita íntima. Con detalles.",
        "{J1}, ¿a quién de este grupo NO le presentarías jamás a alguien que te gusta por miedo a que te lo robe o te deje en ridículo?",
        "{J1}, ¿qué es lo más vergonzoso que has hecho estando borracho/a y que al día siguiente quisiste borrar de tu memoria?",
        "{J1}, di en voz alta cuál es el defecto físico o de personalidad que menos soportas en una pareja.",
        "{J1}, si {J2} y tú tuvierais que compartir piso durante un año entero, ¿por qué motivo acabaríais odiándoos en la primera semana?",
        "{J1}, enseña la carpeta de fotos ocultas o las últimas 5 fotos de tu galería sin explicar nada, o dale a Me rajo.",
        "{J1}, ¿alguna vez has fingido estar enfermo o tener una urgencia para huir de una cita o de quedar con alguien de aquí?",
        "{J1}, ¿quién de esta habitación crees que es más probable que sea infiel y nunca lo confiese?",
        "{J1}, cuenta qué es lo más humillante que has hecho por dinero, por atención o por encajar en un grupo.",
        "{J1}, dile a {J2} qué es lo que todo el mundo piensa de él pero nadie se atreve a decirle a la cara.",
        "{J1}, ¿cuál es tu mayor inseguridad física o personal que intentas disimular siempre delante de los demás?",
        "{J1}, si tuvieras que elegir a una persona de esta sala para contarle tu peor secreto y a otra a la que no le contarías ni la hora, ¿quiénes son?",
        "{J1}, ¿alguna vez has tenido un sueño subido de tono o rarísimo con alguien de este grupo? Di con quién.",
        "{J1}, ¿qué es lo más tóxico o celoso que has hecho por alguien que te gustaba?",
        "{J1}, lee en voz alta el último mensaje que enviaste hablando mal o cotilleando sobre alguien.",
        "{J1}, ¿a quién de aquí ves capaz de vender a sus amigos en cuanto se echa pareja?",
        "{J1}, confiesa cuál ha sido tu peor cita de Tinder, Instagram o fiesta y cómo acabó.",
        "{J1}, si tuvieras que besar ahora mismo a alguien de esta habitación durante 5 segundos, ¿a quién elegirías?",
        "{J1}, ¿qué es lo más ilegal o arriesgado que has hecho sin que te pillen?",
        "{J1}, sé sincero: ¿qué opinas realmente de la última persona con la que estuvo liado/a {J2}?",
        "{J1}, ¿alguna vez te has arrepentido al segundo siguiente de liarte con alguien? Cuenta cómo escapaste.",
        "{J1}, si hoy fuera tu último día y tuvieras que pedir perdón a alguien de esta sala por algo que nunca supo, ¿qué le dirías?",
        "{J1}, ¿cuál es la búsqueda más rara o vergonzosa que has hecho en modo incógnito esta semana?",
        "{J1}, di quién de este grupo crees que tiene más ego sin tener motivos para ello.",
        "{J1}, ¿alguna vez has usado a alguien para dar celos a otra persona? Cuenta la jugada completa.",
        "{J1}, ¿qué es lo que más vergüenza ajena te da de las redes sociales de {J2}?",
        "{J1}, confiesa qué harías si ahora mismo te enteraras de que tu ex se está liando con {J2}.",
        "{J1}, ¿cuál ha sido el motivo más absurdo o cruel por el que has dejado de hablarle a alguien (ghosting)?",
        "{J1}, si tuvieras que casarte por obligación con alguien de esta sala, ¿con quién sería y cuánto tardaríais en divorciaros?",
        "{J1}, di en voz alta qué puntuación te pones en la cama del 1 al 10 y justifícalo delante de todos."
    ]
    
    // 30 RETOS DE CASTIGO SÚPER INCÓMODOS Y DE RISA
    let bancoRetosCastigo = [
        "Deja que {J2} entre en tu Instagram y dé Me gusta a una foto en bañador o de hace más de dos años de tu ex o de quien tú sigas.",
        "Manda un audio de 5 segundos al último chat individual de WhatsApp diciendo: 'Oye, llevo todo el día pensando en lo nuestro...' y no expliques nada durante 15 minutos.",
        "Deja que el grupo elija a un contacto de tu WhatsApp y mándale este mensaje exacto: 'Tenemos que hablar seriamente esta noche, ¿estás libre?'.",
        "Ponte de pie, mira a {J2} a los ojos y dile con voz súper sensual todo lo que le harías si estuvierais solos durante 15 segundos sin reírte.",
        "Deja que {J2} te cambie la foto de perfil de WhatsApp o Instagram por la foto más fea de tu galería durante 1 hora.",
        "Lee en voz alta los últimos 5 mensajes que te has enviado con la persona que más te atrae ahora mismo.",
        "Llama por teléfono a la cuarta persona de tu historial de llamadas recientes, dile 'Me acabo de acordar de ti y me he puesto nervioso/a' y cuelga.",
        "Deja que {J2} escriba lo que quiera en tus Notas de Instagram o estado de WhatsApp y déjalo publicado 30 minutos.",
        "Enseña tu historial de tiempo de uso del móvil y deja que {J2} abra durante 15 segundos la aplicación que más tiempo hayas usado hoy.",
        "Siéntate en el suelo mirando a {J2} y pídele perdón de rodillas como si le hubieras puesto los cuernos, con lágrimas incluidas.",
        "Manda el emoji '😏' o '🔥' a la tercera persona que te salga al darle a compartir en Instagram.",
        "Deja que {J2} revise tus últimos 10 'Me gusta' en Instagram o TikTok y los lea en voz alta.",
        "Ponte en medio de todos y haz tu baile más seductor sin música mirando fijamente a {J2} durante 15 segundos.",
        "Manda un mensaje al grupo de familia o al grupo más serio que tengas diciendo: 'Chicos, tengo algo muy fuerte que confesaros...' y apaga la pantalla 5 minutos.",
        "Deja que {J2} te haga una pregunta extra fuera de la app y tienes prohibido mentir o volver a rajarte.",
        "Haz una captura de pantalla de tu galería ahora mismo (sin ocultar nada) y enséñasela a todos los de la sala.",
        "Imita durante 20 segundos cómo crees que liga {J2} cuando sale de fiesta y lleva dos copas de más.",
        "Deja que {J2} elija un contacto de tu móvil para mandarle un audio diciendo: '¿Te acuerdas de lo que pasó la última vez?'.",
        "Ponte de pie y confiesa en voz alta tres cosas que te ponen nervioso/a de la persona que tienes a tu derecha.",
        "Entrega tu móvil desbloqueado a {J2} durante 20 segundos; solo puede mirar tu galería de fotos recientes.",
        "Canta mirando a los ojos a {J2} una canción romántica como si le estuvieras declarando tu amor secreto.",
        "Manda un WhatsApp a tu ex o a tu último lío que ponga únicamente: '¿Sigues pensando en mí?' o cumple dos retos seguidos.",
        "Haz 15 sentadillas mientras dices en voz alta el nombre de todas las personas con las que te has liado este año.",
        "Deja que {J2} te dibuje algo en la frente o en la mejilla y quédate así hasta que termine la partida.",
        "Pon el altavoz y llama a un amigo que no esté aquí para pedirle consejo sobre un problema inventado súper vergonzoso.",
        "Abre tu bandeja de mensajes directos de Instagram y enseña las últimas 4 conversaciones que tienes arriba del todo.",
        "Mira a {J2} y dile 3 cosas por las que nunca saldrías con él/ella, con total frialdad y sin reírte.",
        "Haz de sirviente de {J2} durante las próximas 3 rondas (si quiere agua o lo que sea, se lo traes tú).",
        "Manda una foto haciéndote el sexy al último chat individual que tengas en WhatsApp.",
        "Ponte en una esquina mirando a la pared durante 1 minuto entero reflexionando sobre por qué eres tan cobarde."
    ]
    
    func agregarJugador(nombre: String) {
        let limpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpio.isEmpty else { return }
        let color = coloresDisponibles[jugadores.count % coloresDisponibles.count]
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            jugadores.append(Jugador(nombre: limpio, colorAvatar: color))
        }
    }
    
    func quitarJugador(_ jugador: Jugador) {
        withAnimation {
            jugadores.removeAll { $0.id == jugador.id }
        }
    }
    
    func reiniciarHistorial() {
        indicesPreguntasUsadas.removeAll()
        indicesRetosUsados.removeAll()
    }
    
    func generarPreguntaPara(indiceTurno: Int) -> String {
        guard !jugadores.isEmpty else { return "" }
        let jugador1 = jugadores[indiceTurno % jugadores.count]
        let otros = jugadores.filter { $0.id != jugador1.id }
        let jugador2 = otros.randomElement() ?? jugador1
        
        if indicesPreguntasUsadas.count >= bancoPreguntas.count {
            indicesPreguntasUsadas.removeAll()
        }
        
        let disponibles = bancoPreguntas.indices.filter { !indicesPreguntasUsadas.contains($0) }
        let indiceElegido = disponibles.randomElement() ?? 0
        indicesPreguntasUsadas.insert(indiceElegido)
        
        let plantilla = bancoPreguntas[indiceElegido]
        return plantilla
            .replacingOccurrences(of: "{J1}", with: jugador1.nombre)
            .replacingOccurrences(of: "{J2}", with: jugador2.nombre)
    }
    
    func generarRetoCastigoPara(indiceTurno: Int) -> String {
        guard !jugadores.isEmpty else { return "" }
        let jugador1 = jugadores[indiceTurno % jugadores.count]
        let otros = jugadores.filter { $0.id != jugador1.id }
        let jugador2 = otros.randomElement() ?? jugador1
        
        if indicesRetosUsados.count >= bancoRetosCastigo.count {
            indicesRetosUsados.removeAll()
        }
        
        let disponibles = bancoRetosCastigo.indices.filter { !indicesRetosUsados.contains($0) }
        let indiceElegido = disponibles.randomElement() ?? 0
        indicesRetosUsados.insert(indiceElegido)
        
        let plantilla = bancoRetosCastigo[indiceElegido]
        return plantilla
            .replacingOccurrences(of: "{J1}", with: jugador1.nombre)
            .replacingOccurrences(of: "{J2}", with: jugador2.nombre)
    }
}

// MARK: - VISTA PRINCIPAL
struct ContentView: View {
    @StateObject private var motor = MotorSinFiltro()
    @StateObject private var narrador = NarradorVoz()
    @State private var enPartida = false
    
    var body: some View {
        ZStack {
            Color(red: 0.06, green: 0.06, blue: 0.09)
                .ignoresSafeArea()
            
            if enPartida {
                PartidaView(motor: motor, narrador: narrador, enPartida: $enPartida)
            } else {
                RegistroJugadoresView(motor: motor, enPartida: $enPartida)
            }
        }
        .preferredColorScheme(.dark)
        .animation(.easeInOut(duration: 0.25), value: enPartida)
    }
}

// MARK: - PANTALLA 1: REGISTRO DE JUGADORES
struct RegistroJugadoresView: View {
    @ObservedObject var motor: MotorSinFiltro
    @Binding var enPartida: Bool
    @State private var nombreNuevo = ""
    @FocusState private var campoEnfocado: Bool
    
    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 8) {
                Text("SIN FILTRO")
                    .font(.system(size: 42, weight: .black, design: .rounded))
                    .tracking(1.5)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(red: 1.0, green: 0.25, blue: 0.55), Color(red: 1.0, green: 0.55, blue: 0.2)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                
                Text("Sube el volumen. Responde o cumple el castigo.")
                    .font(.subheadline)
                    .foregroundStyle(Color(white: 1.0, opacity: 0.6))
            }
            .padding(.top, 20)
            
            HStack(spacing: 12) {
                TextField("Escribe un nombre...", text: $nombreNuevo)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(Color(white: 1.0, opacity: 0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color(white: 1.0, opacity: 0.12), lineWidth: 1)
                    )
                    .focused($campoEnfocado)
                    .submitLabel(.done)
                    .onSubmit {
                        añadir()
                    }
                
                Button(action: añadir) {
                    Image(systemName: "plus")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                        .frame(width: 50, height: 50)
                        .background(
                            LinearGradient(colors: [.pink, .orange], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .disabled(nombreNuevo.trimmingCharacters(in: .whitespaces).isEmpty)
                .opacity(nombreNuevo.trimmingCharacters(in: .whitespaces).isEmpty ? 0.5 : 1)
            }
            .padding(.horizontal)
            
            if motor.jugadores.isEmpty {
                Spacer()
                VStack(spacing: 12) {
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(Color(white: 1.0, opacity: 0.2))
                    Text("Añade al menos 2 jugadores para empezar")
                        .font(.footnote)
                        .foregroundStyle(Color(white: 1.0, opacity: 0.4))
                }
                Spacer()
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 10) {
                        ForEach(motor.jugadores) { jugador in
                            HStack(spacing: 14) {
                                Circle()
                                    .fill(jugador.colorAvatar.gradient)
                                    .frame(width: 40, height: 40)
                                    .overlay(
                                        Text(jugador.inicial)
                                            .font(.headline.bold())
                                            .foregroundStyle(.white)
                                    )
                                
                                Text(jugador.nombre)
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(.white)
                                
                                Spacer()
                                
                                Button {
                                    motor.quitarJugador(jugador)
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(Color(white: 1.0, opacity: 0.3))
                                        .font(.title3)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color(white: 1.0, opacity: 0.06))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    }
                    .padding(.horizontal)
                }
            }
            
            Button {
                campoEnfocado = false
                let impact = UIImpactFeedbackGenerator(style: .medium)
                impact.impactOccurred()
                motor.reiniciarHistorial()
                enPartida = true
            } label: {
                Text("EMPEZAR PARTIDA")
                    .font(.headline.bold())
                    .tracking(1)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(
                        LinearGradient(colors: [.pink, .orange], startPoint: .leading, endPoint: .trailing)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .disabled(motor.jugadores.count < 2)
            .opacity(motor.jugadores.count < 2 ? 0.4 : 1)
            .padding(.horizontal)
            .padding(.bottom, 16)
        }
    }
    
    private func añadir() {
        motor.agregarJugador(nombre: nombreNuevo)
        nombreNuevo = ""
    }
}

// MARK: - PANTALLA 2: PARTIDA CON VOZ
struct PartidaView: View {
    @ObservedObject var motor: MotorSinFiltro
    @ObservedObject var narrador: NarradorVoz
    @Binding var enPartida: Bool
    
    @State private var turno = 0
    @State private var preguntaActual = ""
    @State private var mostrarReto = false
    @State private var retoActual = ""
    @State private var rotacionTarjeta = 0.0
    @State private var mostrarGestionJugadores = false
    
    var jugadorActual: Jugador {
        guard !motor.jugadores.isEmpty else {
            return Jugador(nombre: "", colorAvatar: .pink)
        }
        return motor.jugadores[turno % motor.jugadores.count]
    }
    
    var body: some View {
        VStack(spacing: 24) {
            HStack {
                Button {
                    narrador.callar()
                    enPartida = false
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                        Text("Salir")
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color(white: 1.0, opacity: 0.6))
                }
                
                Spacer()
                
                Text("RONDA \(turno + 1)")
                    .font(.caption.bold())
                    .tracking(1.2)
                    .foregroundStyle(Color(white: 1.0, opacity: 0.7))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Color(white: 1.0, opacity: 0.08))
                    .clipShape(Capsule())
                
                Spacer()
                
                HStack(spacing: 8) {
                    Button {
                        narrador.vozActiva.toggle()
                        if narrador.vozActiva {
                            narrador.leer(preguntaActual)
                        } else {
                            narrador.callar()
                        }
                    } label: {
                        Image(systemName: narrador.vozActiva ? "speaker.wave.2.fill" : "speaker.slash.fill")
                            .font(.subheadline)
                            .foregroundStyle(narrador.vozActiva ? .pink : .gray)
                            .padding(8)
                            .background(Color(white: 1.0, opacity: 0.08))
                            .clipShape(Circle())
                    }
                    
                    Button {
                        mostrarGestionJugadores = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "person.crop.circle.badge.minus")
                            Text("\(motor.jugadores.count)")
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color(red: 1.0, green: 0.55, blue: 0.0, opacity: 0.15))
                        .clipShape(Capsule())
                    }
                }
            }
            .padding(.horizontal)
            .padding(.top, 8)
            
            VStack(spacing: 10) {
                Circle()
                    .fill(jugadorActual.colorAvatar.gradient)
                    .frame(width: 64, height: 64)
                    .overlay(
                        Text(jugadorActual.inicial)
                            .font(.title2.bold())
                            .foregroundStyle(.white)
                    )
                
                Text("Turno de \(jugadorActual.nombre)")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
            }
            
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(white: 1.0, opacity: 0.11), Color(white: 1.0, opacity: 0.05)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(Color(white: 1.0, opacity: 0.15), lineWidth: 1)
                    )
                
                VStack(spacing: 16) {
                    Text("VERDAD INCÓMODA")
                        .font(.caption.bold())
                        .tracking(1.5)
                        .foregroundStyle(.orange)
                    
                    Text(preguntaActual)
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                        .padding(.horizontal, 24)
                    
                    Label("Toca para repetir voz", systemImage: "waveform")
                        .font(.caption2)
                        .foregroundStyle(Color(white: 1.0, opacity: 0.35))
                        .padding(.top, 4)
                }
                .padding(.vertical, 26)
            }
            .frame(maxWidth: .infinity, minHeight: 280, maxHeight: 360)
            .padding(.horizontal)
            .rotation3DEffect(.degrees(rotacionTarjeta), axis: (x: 0, y: 1, z: 0))
            .onTapGesture {
                narrador.leer(preguntaActual)
            }
            
            Spacer()
            
            VStack(spacing: 14) {
                Button {
                    let impact = UIImpactFeedbackGenerator(style: .light)
                    impact.impactOccurred()
                    siguienteTurno()
                } label: {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Respondida")
                    }
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(Color(red: 0.15, green: 0.75, blue: 0.35))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                
                Button {
                    activarCastigo()
                } label: {
                    HStack {
                        Image(systemName: "flame.fill")
                        Text("ME RAJO (RETO OBLIGATORIO)")
                    }
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(
                        LinearGradient(colors: [.red, .pink], startPoint: .leading, endPoint: .trailing)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 16)
        }
        .onAppear {
            preguntaActual = motor.generarPreguntaPara(indiceTurno: turno)
            narrador.leer(preguntaActual)
        }
        .sheet(isPresented: $mostrarReto) {
            RetoCastigoView(jugador: jugadorActual, reto: retoActual, narrador: narrador) {
                mostrarReto = false
                siguienteTurno()
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $mostrarGestionJugadores) {
            GestionJugadoresEnVivoView(motor: motor) {
                if motor.jugadores.count < 2 {
                    narrador.callar()
                    mostrarGestionJugadores = false
                    enPartida = false
                } else {
                    preguntaActual = motor.generarPreguntaPara(indiceTurno: turno)
                    narrador.leer(preguntaActual)
                }
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }
    
    private func siguienteTurno() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
            rotacionTarjeta += 360
        }
        turno += 1
        preguntaActual = motor.generarPreguntaPara(indiceTurno: turno)
        narrador.leer(preguntaActual)
    }
    
    private func activarCastigo() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.warning)
        
        let indice = turno % motor.jugadores.count
        motor.jugadores[indice].rajadas += 1
        retoActual = motor.generarRetoCastigoPara(indiceTurno: turno)
        narrador.leer("¡\(jugadorActual.nombre) se ha rajado! Castigo obligatorio: \(retoActual)", esCastigo: true)
        mostrarReto = true
    }
}

// MARK: - MODAL GESTIÓN JUGADORES
struct GestionJugadoresEnVivoView: View {
    @ObservedObject var motor: MotorSinFiltro
    @Environment(\.dismiss) var dismiss
    @State private var nuevoNombre = ""
    let alCambiarJugadores: () -> Void
    
    var body: some View {
        ZStack {
            Color(red: 0.08, green: 0.08, blue: 0.11)
                .ignoresSafeArea()
            
            VStack(spacing: 20) {
                Text("Jugadores en partida")
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                    .padding(.top, 24)
                
                HStack(spacing: 10) {
                    TextField("Añadir jugador tardón...", text: $nuevoNombre)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(Color(white: 1.0, opacity: 0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    
                    Button {
                        motor.agregarJugador(nombre: nuevoNombre)
                        nuevoNombre = ""
                        alCambiarJugadores()
                    } label: {
                        Image(systemName: "plus")
                            .bold()
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(Color.orange)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .disabled(nuevoNombre.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding(.horizontal)
                
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 10) {
                        ForEach(motor.jugadores) { jugador in
                            HStack(spacing: 14) {
                                Circle()
                                    .fill(jugador.colorAvatar.gradient)
                                    .frame(width: 38, height: 38)
                                    .overlay(
                                        Text(jugador.inicial)
                                            .font(.subheadline.bold())
                                            .foregroundStyle(.white)
                                    )
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(jugador.nombre)
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(.white)
                                    if jugador.rajadas > 0 {
                                        Text("Se ha rajado \(jugador.rajadas) \(jugador.rajadas == 1 ? "vez" : "veces")")
                                            .font(.caption)
                                            .foregroundStyle(Color(red: 1.0, green: 0.3, blue: 0.3))
                                    }
                                }
                                
                                Spacer()
                                
                                Button {
                                    motor.quitarJugador(jugador)
                                    alCambiarJugadores()
                                } label: {
                                    Text("Quitar")
                                        .font(.caption.bold())
                                        .foregroundStyle(.red)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(Color(red: 1.0, green: 0.2, blue: 0.2, opacity: 0.15))
                                        .clipShape(Capsule())
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color(white: 1.0, opacity: 0.06))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    }
                    .padding(.horizontal)
                }
                
                Button {
                    dismiss()
                } label: {
                    Text("Volver al juego")
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color(white: 1.0, opacity: 0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .padding(.horizontal)
                .padding(.bottom, 16)
            }
        }
    }
}

// MARK: - MODAL RETO OBLIGATORIO
struct RetoCastigoView: View {
    let jugador: Jugador
    let reto: String
    @ObservedObject var narrador: NarradorVoz
    let alCompletar: () -> Void
    
    var body: some View {
        ZStack {
            Color(red: 0.09, green: 0.05, blue: 0.07)
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Text("🔥 RETO DE CASTIGO 🔥")
                        .font(.caption.bold())
                        .tracking(2)
                        .foregroundStyle(.red)
                    
                    Text("\(jugador.nombre) se ha rajado")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                }
                .padding(.top, 24)
                
                Text(reto)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(24)
                    .frame(maxWidth: .infinity)
                    .background(Color(white: 1.0, opacity: 0.07))
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(Color(red: 1.0, green: 0.2, blue: 0.2, opacity: 0.4), lineWidth: 1.5)
                    )
                    .padding(.horizontal)
                    .onTapGesture {
                        narrador.leer(reto, esCastigo: true)
                    }
                
                Spacer()
                
                Button {
                    let impact = UIImpactFeedbackGenerator(style: .medium)
                    impact.impactOccurred()
                    alCompletar()
                } label: {
                    Text("Reto cumplido, siguiente turno")
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            LinearGradient(colors: [.orange, .pink], startPoint: .leading, endPoint: .trailing)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
        }
    }
}
