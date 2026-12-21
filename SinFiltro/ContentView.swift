import SwiftUI
import Combine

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
    
    let bancoPreguntas = [
        "{J1}, sé brutalmente honesto: ¿quién de esta habitación crees que tiene peor gusto vistiendo y por qué?",
        "{J1}, si tuvieras que borrar de tu vida para siempre a {J2} o a tu ex más reciente, ¿a quién eliges?",
        "{J1}, enseña ahora mismo tus últimas 3 búsquedas en Google o dale a 'Me rajo'.",
        "{J1}, ¿cuál es la mentira más gorda que has soltado para escaquearte de quedar con alguien de aquí?",
        "{J1}, mira fijamente a {J2} y dile cuál es su mayor defecto. Si te ríes o suavizas el golpe, te rajas.",
        "{J1}, ¿a quién de este grupo le confiarías un secreto de vida o muerte y a quién NO se lo contarías jamás?",
        "{J1}, ¿qué es lo más patético o arrastrado que has hecho por llamar la atención de alguien que te gustaba?",
        "{J1}, si todos aquí tuvieran que votar quién tiene más probabilidades de acabar en la cárcel por una tontería, ¿por qué serías tú?",
        "{J1}, confiesa algo que hayas hecho este mes y que te daría vergüenza ajena contarle a tus padres.",
        "{J1}, abre tu galería y enseña la última foto que hiciste sin explicar el contexto, o pulsa 'Me rajo'.",
        "{J1}, ¿alguna vez te ha caído mal alguien de esta sala al principio? Di quién y por qué.",
        "{J1}, del 1 al 10, ¿qué nota le pones a {J2} ligando y qué consejo le darías para mejorar?"
    ]
    
    let bancoRetosCastigo = [
        "Deja que {J2} entre en tu Instagram y dé 'Me gusta' a una foto antigua (de hace más de un año) de quien quiera.",
        "Manda un audio de 5 segundos al último chat de WhatsApp diciendo: 'Tenemos que hablar seriamente de lo de ayer' y no respondas en 10 minutos.",
        "Deja que el grupo elija a un contacto de tu móvil y mándale un mensaje que diga únicamente: '¿Estás despierto/a?'.",
        "Ponte de pie, mira a {J2} a los ojos y declárale tu amor eterno como si estuvieras en una telenovela durante 15 segundos sin reírte.",
        "Enseña en voz alta el tiempo de uso de tu móvil hoy y qué aplicación has usado más horas esta semana.",
        "Deja que {J2} te cambie el estado de WhatsApp o la biografía de Instagram durante las próximas 2 horas.",
        "Llama por teléfono a la tercera persona de tu lista de llamadas recientes y dile 'Solo llamaba para decirte que eres increíble' y cuelga.",
        "Lee en voz alta el último mensaje enviado y recibido en tu chat más reciente de WhatsApp o Instagram."
    ]
    
    func agregarJugador(nombre: String) {
        let limpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpio.isEmpty else { return }
        let color = coloresDisponibles[jugadores.count % coloresDisponibles.count]
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            jugadores.append(Jugador(nombre: limpio, colorAvatar: color))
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
    @State private var enPartida = false
    
    var body: some View {
        ZStack {
            Color(red: 0.06, green: 0.06, blue: 0.09)
                .ignoresSafeArea()
            
            if enPartida {
                PartidaView(motor: motor, enPartida: $enPartida)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            } else {
                RegistroJugadoresView(motor: motor, enPartida: $enPartida)
                    .transition(.opacity)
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
                
                Text("Responde con la verdad o cumple el castigo.")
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
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(Array(motor.jugadores.enumerated()), id: \.element.id) { index, jugador in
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
                                    withAnimation {
                                        motor.jugadores.remove(at: index)
                                    }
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
                    .shadow(color: Color.pink.opacity(0.35), radius: 12, y: 6)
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

// MARK: - PANTALLA 2: PARTIDA
struct PartidaView: View {
    @ObservedObject var motor: MotorSinFiltro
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
                
                Button {
                    mostrarGestionJugadores = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "person.crop.circle.badge.minus")
                        Text("\(motor.jugadores.count)")
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.orange.opacity(0.15))
                    .clipShape(Capsule())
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
                    .shadow(color: jugadorActual.colorAvatar.opacity(0.5), radius: 10)
                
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
                    .shadow(color: Color.black.opacity(0.3), radius: 20, y: 10)
                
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
                }
                .padding(.vertical, 30)
            }
            .frame(maxWidth: .infinity, minHeight: 280, maxHeight: 340)
            .padding(.horizontal)
            .rotation3DEffect(.degrees(rotacionTarjeta), axis: (x: 0, y: 1, z: 0))
            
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
                    .background(Color.green.opacity(0.85))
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
                    .shadow(color: Color.red.opacity(0.35), radius: 10, y: 5)
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 16)
        }
        .onAppear {
            preguntaActual = motor.generarPreguntaPara(indiceTurno: turno)
        }
        .sheet(isPresented: $mostrarReto) {
            RetoCastigoView(jugador: jugadorActual, reto: retoActual) {
                mostrarReto = false
                siguienteTurno()
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $mostrarGestionJugadores) {
            GestionJugadoresEnVivoView(motor: motor) {
                if motor.jugadores.count < 2 {
                    mostrarGestionJugadores = false
                    enPartida = false
                } else {
                    preguntaActual = motor.generarPreguntaPara(indiceTurno: turno)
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
    }
    
    private func activarCastigo() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.warning)
        
        let indice = turno % motor.jugadores.count
        motor.jugadores[indice].rajadas += 1
        retoActual = motor.generarRetoCastigoPara(indiceTurno: turno)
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
                
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(Array(motor.jugadores.enumerated()), id: \.element.id) { index, jugador in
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
                                            .foregroundStyle(Color.red.opacity(0.8))
                                    }
                                }
                                
                                Spacer()
                                
                                Button {
                                    withAnimation {
                                        motor.jugadores.remove(at: index)
                                        alCambiarJugadores()
                                    }
                                } label: {
                                    Text("Quitar")
                                        .font(.caption.bold())
                                        .foregroundStyle(.red)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(Color.red.opacity(0.15))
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
                            .stroke(Color.red.opacity(0.4), lineWidth: 1.5)
                    )
                    .padding(.horizontal)
                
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
