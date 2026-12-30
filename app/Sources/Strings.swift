import Foundation

// Textos do app no idioma do Mac: inglês, português ou espanhol. Outro idioma usa inglês.
enum L {
    static let language: String = {
        let code = String((Locale.preferredLanguages.first ?? "en").prefix(2))
        return ["en", "pt", "es"].contains(code) ? code : "en"
    }()

    private static func pick(_ en: String, _ pt: String, _ es: String) -> String {
        switch language {
        case "pt": pt
        case "es": es
        default: en
        }
    }

    static let title = pick("Memory", "Memória", "Memoria")
    static let searchField = pick("Search the old conversations", "Buscar nas conversas antigas", "Buscar en las conversaciones antiguas")
    static let ok = pick("all good", "tudo certo", "todo bien")
    static let approve = pick("needs approval", "falta aprovar", "falta aprobar")
    static let repairNeeded = pick("needs repair", "precisa de reparo", "hay que reparar")
    static let checking = pick("checking", "verificando", "comprobando")
    static let nothingFound = pick("Nothing found. Try different words.", "Nada encontrado. Tente outras palavras.", "No se encontró nada. Prueba otras palabras.")
    static let copied = pick("Copied. Paste it in any agent.", "Pedido copiado. Cole em qualquer agente.", "Copiado. Pégalo en cualquier agente.")
    static let copyHint = pick("Copy a request to continue this conversation in another agent", "Copiar um pedido para continuar esta conversa em outro agente", "Copiar una petición para continuar esta conversación en otro agente")
    static let openAtLogin = pick("Open when the Mac starts", "Abrir ao iniciar o Mac", "Abrir al iniciar la Mac")
    static let check = pick("Check", "Verificar", "Comprobar")
    static let repair = pick("Repair", "Reparar", "Reparar")
    static let quit = pick("Quit", "Sair", "Salir")
    static let noCommand = pick("The memoria command is not inside the app.", "O comando memoria não está dentro do app.", "El comando memoria no está dentro de la app.")
    static let commandFailed = pick("The memoria command failed.", "O comando memoria falhou.", "El comando memoria falló.")
    static let loginFailed = pick("Could not change this setting:", "Não consegui mudar esta opção:", "No se pudo cambiar esta opción:")

    static func footer(_ sessions: String, _ time: String) -> String {
        pick("\(sessions) conversations · checked at \(time)", "\(sessions) conversas · verificado às \(time)", "\(sessions) conversaciones · comprobado a las \(time)")
    }

    static func request(_ id: String, _ title: String) -> String {
        pick("Use deja to read the conversation \(id) (\(title)) and continue from there.",
             "Use o deja para ler a conversa \(id) (\(title)) e continue a partir dela.",
             "Usa deja para leer la conversación \(id) (\(title)) y continúa desde ahí.")
    }
}
