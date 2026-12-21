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
        
        // Limpiamos emojis para que la voz los lea fluido
        let textoLimpio = texto.replacingOccurrences(of: "🔥", with: "")
        let utterance = AVSpeechUtterance(string: textoLimpio)
        utterance.voice = AVSpeechSynthesisVoice(language: "es-ES")
        
        if esCastigo {
            // Tono más grave y dramático para los castigos
            utterance.pitchMultiplier = 0.85
            utterance.rate = 0.48
        } else {
            // Tono natural y con ritmo de presentador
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
    
    private let coloresDisponibles: [Color] = [
        .pink, .orange, .purple, .blue, .mint, .indigo, .red, .teal
    ]
    
    // Banco de preguntas incómodas y de pura risa
    let bancoPreguntas = [
        "{J1}, ¿cuál ha sido el momento más 'tierra trágame' de tu vida en un baño ajeno o público? Cuéntalo con detalles.",
        "{J1}, sé sincero: si {J2} y tú os quedáis atrapados en una isla desierta, ¿cuántos días tardarías en comértelo y por qué?",
        "{J1}, imita ahora mismo la cara y el sonido que haces cuando te das un golpe en el dedo pequeño del pie, o pulsa Me rajo.",
        "{J1}, ¿cuál es la excusa más patética y ridícula que has inventado para no quedar con alguien o salir de una cita?",
        "{J1}, enseña la foto más vergonzosa, fea o rara que tengas en tu galería de este mes, o dale a Me rajo.",
        "{J1}, si tu historial de búsquedas de Google se proyectara ahora mismo en la pared, ¿por qué búsqueda pedirías perdón primero?",
        "{J1}, mira fijamente a {J2} y dile qué animal te recuerda su cara cuando está recién levantado. Si te ríes antes de decirlo, te rajas.",
        "{J1}, ¿alguna vez has saludado con entusiasmo por la calle a alguien que NO te estaba saludando a ti? Representa cómo disimulaste.",
        "{J1}, confiesa cuál es tu talento más inútil o absurdo y demuéstralo ahora mismo delante de todos.",
        "{J1}, si tuvieras que elegir a alguien de esta sala para que gestione tu cuenta bancaria durante un año, ¿a quién elegirías y a quién NO dejarías ni 5 euros?",
        "{J1}, cuenta la vez que más vergüenza ajena sentiste por culpa de un amigo o familiar en público.",
        "{J1}, ¿qué es lo más infantil que sigues haciendo a escondidas cuando crees que nadie te mira?",
        "{J1}, si {J2} fuera el protagonista de una película de terror, ¿por qué tontería moriría en los primeros cinco minutos?",
        "{J1}, lee en voz alta el último audio que mandaste por WhatsApp pero con voz de tráiler de película de acción."
    ]
    
    // Banco de retos de risa e incómodos cuando alguien pulsa "¡ME RAJO!"
    let bancoRetosCastigo = [
        "Ponte de pie, mira a {J2} a los ojos y pídele matrimonio como si estuvieras en una telenovela mexicana llorando, durante 15 segundos sin reírte.",
        "Manda un audio de 4 segundos al último chat de WhatsApp diciendo únicamente: 'Ya he escondido el paquete, no mires atrás' y guarda el móvil 10 minutos.",
        "Habla con acento extranjero exagerado (el que elija {J2}) cada vez que abras la boca hasta que te vuelva a tocar turno.",
        "Deja que {J2} te haga el peinado más ridículo posible con lo que haya por aquí y aguanta así toda la partida.",
        "Haz tu mejor imitación de un dinosaurio pidiendo un café en un bar durante 15 segundos. Si no das risa, repites.",
        "Deja que el grupo elija a un contacto de tu WhatsApp y mándale solo este mensaje: 'Tenemos que hablar de lo del martes...'.",
        "Ponte en medio de la sala y haz el baile más ridículo que sepas sin música durante 15 segundos mientras todos te miran serios.",
        "Deja que {J2} entre en tu Instagram y dé Me gusta a una foto de hace más de dos años de quien él decida.",
        "Di un trabalenguas rápido tres veces seguidas; si te trabas una sola vez, tienes que darle un abrazo dramático a {J2} pidiéndole perdón.",
        "Canta el estribillo de tu canción favorita como si estuvieras cantando ópera en un teatro lleno."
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
    
    func generarPreguntaPara(indiceTurno: Int) -> String {
        guard !jugadores.isEmpty else { return "" }
        let jugador1 = jugadores[indiceTurno % jugadores.count]
        let otros = jugadores.filter { $0.id != jugador1.id }
        let jugador2 = otros.randomElement() ?? jugador1
        
        let plantilla = bancoPreguntas.randomElement() ?? ""
        return plantilla
            .replacingOccurrences(of: "{J1}", with: jugador1.nombre)
            .replacingOccurrences(of: "{J2}", with: jugador2.nombre)
    }
    
    func generarRetoCastigoPara(indiceTurno: Int) -> String {
        guard !jugadores.isEmpty else { return "" }
        let jugador1 = jugadores[indiceTurno % jugadores.count]
        let otros = jugadores.filter { $0.id != jugador1.id }
        let jugador2 = otros.randomElement() ?? jugador1
        
        let plantilla = bancoRetosCastigo.randomElement() ?? ""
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
                    // Botón activar/silenciar voz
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
                    
                    // Botón quitar/añadir jugadores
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
            
            // Tarjeta central (tocarla repite la voz en alto)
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
                        .font(.system(size: 22, weight: .bold, design: .rounded))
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
            .frame(maxWidth: .infinity, minHeight: 280, maxHeight: 350)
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
