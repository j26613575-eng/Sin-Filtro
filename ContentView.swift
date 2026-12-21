import SwiftUI

struct ContentView: View {
    @StateObject private var motor = MotorSinFiltro()
    @State private var enPartida = false
    
    var body: some View {
        NavigationStack {
            if enPartida {
                PartidaView(motor: motor, enPartida: $enPartida)
            } else {
                RegistroJugadoresView(motor: motor, enPartida: $enPartida)
            }
        }
        .preferredColorScheme(.dark)
    }
}

// PANTALLA 1: Añadir jugadores y hacerse el selfie
struct RegistroJugadoresView: View {
    @ObservedObject var motor: MotorSinFiltro
    @Binding var enPartida: Bool
    
    @State private var nombreNuevo = ""
    @State private var selfieTemporal: UIImage?
    @State private var mostrarCamara = false
    @State private var procesandoFoto = false
    
    var body: some View {
        VStack(spacing: 20) {
            Text("SIN FILTRO")
                .font(.system(size: 40, weight: .black, design: .rounded))
                .foregroundStyle(.linearGradient(colors: [.pink, .orange], startPoint: .leading, endPoint: .trailing))
            
            Text("Hazte un selfie. Si te rajas, tu carrete habla por ti.")
                .font(.subheadline)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
            
            // Formulario para añadir jugador
            HStack {
                TextField("Nombre del jugador...", text: $nombreNuevo)
                    .textFieldStyle(.roundedBorder)
                
                Button {
                    mostrarCamara = true
                } label: {
                    Label("Selfie", systemImage: "camera.fill")
                        .bold()
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                .disabled(nombreNuevo.trimmingCharacters(in: .whitespaces).isEmpty || procesandoFoto)
            }
            .padding(.horizontal)
            
            // Lista de jugadores registrados
            List(motor.jugadores) { jugador in
                HStack(spacing: 15) {
                    Image(uiImage: jugador.selfieInicial)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 50, height: 50)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color.orange, lineWidth: 2))
                    
                    Text(jugador.nombre)
                        .font(.headline)
                    
                    Spacer()
                    
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundColor(.green)
                }
            }
            .listStyle(.plain)
            
            // Botón para arrancar
            if motor.escaneando {
                VStack(spacing: 8) {
                    ProgressView(value: motor.progresoEscaneo)
                        .tint(.pink)
                    Text("Buscando vuestras peores caras en la galería...")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                .padding()
            } else {
                Button {
                    Task {
                        await motor.escanearGaleria()
                        enPartida = true
                    }
                } label: {
                    Text("EMPEZAR PARTIDA (\(motor.jugadores.count))")
                        .font(.headline).bold()
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .buttonStyle(.borderedProminent)
                .tint(.pink)
                .disabled(motor.jugadores.count < 2)
                .padding()
            }
        }
        .sheet(isPresented: $mostrarCamara) {
            CamaraSelfie(imagenCapturada: $selfieTemporal)
        }
        .onChange(of: selfieTemporal) { _, nuevaFoto in
            guard let foto = nuevaFoto else { return }
            procesandoFoto = true
            Task {
                await motor.registrarJugador(nombre: nombreNuevo.trimmingCharacters(in: .whitespaces), selfie: foto)
                nombreNuevo = ""
                selfieTemporal = nil
                procesandoFoto = false
            }
        }
    }
}

// PANTALLA 2: Turnos, preguntas y botón "¡ME RAJO!"
struct PartidaView: View {
    @ObservedObject var motor: MotorSinFiltro
    @Binding var enPartida: Bool
    
    @State private var turno = 0
    @State private var preguntaActual = ""
    @State private var mostrarCastigo = false
    @State private var fotoCastigo: UIImage?
    
    var jugadorActual: Jugador {
        motor.jugadores[turno % motor.jugadores.count]
    }
    
    var body: some View {
        VStack(spacing: 25) {
            HStack {
                Button("Salir") {
                    enPartida = false
                }
                .foregroundColor(.gray)
                Spacer()
                Text("Ronda \(turno + 1)")
                    .font(.caption).bold()
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.1))
                    .clipShape(Capsule())
            }
            
            // Avatar y nombre del jugador del turno
            VStack(spacing: 8) {
                Image(uiImage: jugadorActual.selfieInicial)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 80, height: 80)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.pink, lineWidth: 3))
                
                Text("Turno de \(jugadorActual.nombre)")
                    .font(.title2).bold()
            }
            
            // Tarjeta de pregunta
            Text(preguntaActual)
                .font(.title3).bold()
                .multilineTextAlignment(.center)
                .padding(25)
                .frame(maxWidth: .infinity, minHeight: 240)
                .background(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(Color(.systemGray6))
                        .shadow(color: .pink.opacity(0.2), radius: 15)
                )
            
            Spacer()
            
            // Botones de acción
            VStack(spacing: 14) {
                Button {
                    siguienteTurno()
                } label: {
                    Text("Respondida (Siguiente)")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                
                Button {
                    ejecutarCastigo()
                } label: {
                    Text("😱 ¡ME RAJO!")
                        .font(.headline).bold()
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
            }
        }
        .padding()
        .onAppear {
            preguntaActual = motor.generarPreguntaPara(indiceTurno: turno)
        }
        .sheet(isPresented: $mostrarCastigo) {
            CastigoView(jugador: jugadorActual, foto: fotoCastigo) {
                mostrarCastigo = false
                siguienteTurno()
            }
        }
    }
    
    func siguienteTurno() {
        turno += 1
        preguntaActual = motor.generarPreguntaPara(indiceTurno: turno)
    }
    
    func ejecutarCastigo() {
        // Vibración de alarma al rajarse
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.error)
        
        // Saca una foto encontrada en el carrete o, si no hay, su selfie inicial
        fotoCastigo = jugadorActual.fotosEncontradas.randomElement() ?? jugadorActual.selfieInicial
        mostrarCastigo = true
    }
}

// PANTALLA 3: Exposición pública al rajarse
struct CastigoView: View {
    let jugador: Jugador
    let foto: UIImage?
    let alContinuar: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            Text("🚨 SIN FILTRO EXPOSE 🚨")
                .font(.headline).bold()
                .foregroundColor(.red)
                .padding(.top)
            
            Text("\(jugador.nombre) ha preferido enseñar esto antes que responder:")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundColor(.gray)
            
            if let img = foto {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.red, lineWidth: 4)
                    )
                    .shadow(radius: 10)
            }
            
            Spacer()
            
            Button {
                alContinuar()
            } label: {
                Text("Asumir la vergüenza y seguir")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
        }
        .padding()
    }
}
