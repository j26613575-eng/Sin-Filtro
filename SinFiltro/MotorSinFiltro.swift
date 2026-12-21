import SwiftUI
import Vision
import Photos

struct Jugador: Identifiable {
    let id = UUID()
    let nombre: String
    let selfieInicial: UIImage
    let huellaFacial: VNFeaturePrintObservation?
    var fotosEncontradas: [UIImage] = []
}

@MainActor
class MotorSinFiltro: ObservableObject {
    @Published var jugadores: [Jugador] = []
    @Published var escaneando = false
    @Published var progresoEscaneo: Double = 0.0
    
    let bancoPreguntas = [
        "{J1}, sé 100 % honesto: ¿quién de esta habitación crees que tiene peor gusto vistiendo?",
        "{J1}, si tuvieras que borrar de tu vida para siempre a {J2} o a tu ex más reciente, ¿a quién eliges y por qué?",
        "{J1}, enseña la última búsqueda de tu historial de Google o dale a 'Me rajo'.",
        "{J1}, ¿cuál es la mentira más absurda que has dicho para escaquearte de un plan con alguien de aquí?",
        "{J1}, mira a los ojos a {J2} y dile qué es lo que menos te gusta de su personalidad. Si te ríes, castigo.",
        "{J1}, deja que {J2} envíe un emoji aleatorio al último chat de tu WhatsApp o rájete.",
        "{J1}, ¿qué es lo más vergonzoso que has hecho por llamar la atención de alguien que te gustaba?",
        "{J1}, del 1 al 10, ¿qué nota le pones a {J2} como compañero de piso ideal y por qué?",
        "{J1}, confiesa algo que hayas hecho esta semana y que te daría vergüenza contarle a tu madre.",
        "{J1}, si todos aquí tuvieran que votar quién acaba antes detenido por una tontería, ¿por qué te votarían a ti?"
    ]
    
    // Detecta las caras en la foto y extrae la huella matemática de cada rostro
    func obtenerHuellasDeCaras(en imagen: UIImage) async -> [VNFeaturePrintObservation] {
        guard let cgImage = imagen.cgImage else { return [] }
        
        let faceRequest = VNDetectFaceRectanglesRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        
        do {
            try handler.perform([faceRequest])
            guard let caras = faceRequest.results, !caras.isEmpty else { return [] }
            
            var huellas: [VNFeaturePrintObservation] = []
            let width = CGFloat(cgImage.width)
            let height = CGFloat(cgImage.height)
            
            for cara in caras {
                // Convertir coordenadas normalizadas de Vision a píxeles de la imagen
                let rect = CGRect(
                    x: cara.boundingBox.origin.x * width,
                    y: (1 - cara.boundingBox.origin.y - cara.boundingBox.height) * height,
                    width: cara.boundingBox.width * width,
                    height: cara.boundingBox.height * height
                )
                
                if let caraRecortada = cgImage.cropping(to: rect) {
                    let printRequest = VNGenerateImageFeaturePrintRequest()
                    let printHandler = VNImageRequestHandler(cgImage: caraRecortada, options: [:])
                    try printHandler.perform([printRequest])
                    if let resultado = printRequest.results?.first as? VNFeaturePrintObservation {
                        huellas.append(resultado)
                    }
                }
            }
            return huellas
        } catch {
            return []
        }
    }
    
    func registrarJugador(nombre: String, selfie: UIImage) async {
        let huellas = await obtenerHuellasDeCaras(en: selfie)
        let nuevo = Jugador(nombre: nombre, selfieInicial: selfie, huellaFacial: huellas.first)
        jugadores.append(nuevo)
    }
    
    func escanearGaleria() async {
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        guard status == .authorized || status == .limited else { return }
        
        escaneando = true
        progresoEscaneo = 0.0
        
        let opciones = PHFetchOptions()
        opciones.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        opciones.fetchLimit = 80
        
        let assets = PHAsset.fetchAssets(with: .image, options: opciones)
        let total = assets.count
        guard total > 0 else {
            escaneando = false
            return
        }
        
        let manager = PHImageManager.default()
        let reqOptions = PHImageRequestOptions()
        reqOptions.isSynchronous = true
        reqOptions.deliveryMode = .fastFormat
        
        for i in 0..<total {
            let asset = assets.object(at: i)
            manager.requestImage(for: asset, targetSize: CGSize(width: 600, height: 600), contentMode: .aspectFit, options: reqOptions) { imagen, _ in
                if let img = imagen {
                    Task {
                        await self.compararConJugadores(imagen: img)
                    }
                }
            }
            progresoEscaneo = Double(i + 1) / Double(total)
        }
        
        escaneando = false
    }
    
    private func compararConJugadores(imagen: UIImage) async {
        let huellasEnFoto = await obtenerHuellasDeCaras(en: imagen)
        guard !huellasEnFoto.isEmpty else { return }
        
        for index in jugadores.indices {
            guard let huellaJugador = jugadores[index].huellaFacial else { continue }
            
            for huellaCara in huellasEnFoto {
                var distancia: Float = 0
                do {
                    try huellaJugador.computeDistance(&distancia, to: huellaCara)
                    if distancia < 0.65 {
                        jugadores[index].fotosEncontradas.append(imagen)
                        break
                    }
                } catch {
                    continue
                }
            }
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
}
