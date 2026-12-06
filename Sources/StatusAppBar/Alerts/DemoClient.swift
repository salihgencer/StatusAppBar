// YALNIZCA MAS (ücretli App Store sürümü) — bkz. BuildVariant.swift.
#if MAS

import Foundation

/// Demo sağlayıcısı: anahtar ve bağlantı gerektirmez — analizi cihaz
/// üzerinde, canlı ölçümden üretir. App Review'ın 2.1(a) "demonstration
/// mode" isteği için eklendi; anahtarı olmayan kullanıcı da özelliği
/// buradan deneyebilir.
///
/// AKIŞ: ilk turda proses listesini araçla sorar (agent döngüsü uçtan uca
/// çalışır), ikinci turda gerçek ölçümü yoruma katar. Bulut modeli gibi
/// davranır ama hiçbir veri Mac'ten çıkmaz.
final class DemoClient: AIClient {

    func stream(messages: [AIMessage], tools: [AITool]) -> AsyncThrowingStream<AIEvent, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    for event in self.events(for: messages) {
                        try Task.checkCancellation()
                        // SSE akışı hissi: metin parça parça gelir.
                        if case .text = event {
                            try await Task.sleep(for: .milliseconds(20))
                        }
                        continuation.yield(event)
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    func listModels() async throws -> [String] { ["demo-analyst"] }

    // MARK: - Tur mantığı

    private func events(for messages: [AIMessage]) -> [AIEvent] {
        guard let last = messages.last else { return [] }

        switch last {
        case .user(let text):
            if text.contains("# Sistem Durumu") {
                // İlk rapor veya "güncel durum": analizi canlı listeyle
                // temellendirmek için aracı çağır, döngü turlasın.
                var events = chunks(of: intro).map { AIEvent.text($0) }
                events.append(.toolCall(AIToolCall(
                    id: "demo-list-processes",
                    name: AITool.listProcesses.rawValue)))
                return events
            }
            return chunks(of: followUp).map { AIEvent.text($0) }
        case .toolResult(_, _, let content):
            return chunks(of: analysis(from: content)).map { AIEvent.text($0) }
        case .model:
            return []
        }
    }

    /// Akış hissi için metni küçük parçalara böler (SSE taklidi).
    private func chunks(of text: String) -> [String] {
        var out: [String] = []
        var current = ""
        for ch in text {
            current.append(ch)
            if current.count >= 24 {
                out.append(current)
                current = ""
            }
        }
        if !current.isEmpty { out.append(current) }
        return out
    }

    // MARK: - Metinler
    //
    // Sohbet penceresinde kullanıcıya görünür; arayüz hangi dildeyse o
    // dilde olmalı (AILocale). Demo, App Review'a "önce bunu dene" diye
    // gösterilen yol — burada dil karışırsa 2.1(a) reddi tekrarlanır.

    private var intro: String {
        switch AILocale.language {
        case .tr: return "Demo modu açık — analiz cihaz üzerinde üretilir, hiçbir veri Mac'ten çıkmaz. Yorumu canlı ölçüme dayandırmak için proses listesini sorguluyorum."
        case .en: return "Demo mode is on — the analysis is generated on-device; no data leaves this Mac. I'm querying the process list to ground the assessment in live measurements."
        case .de: return "Der Demo-Modus ist aktiv — die Analyse wird auf dem Gerät erzeugt, keine Daten verlassen diesen Mac. Ich frage die Prozessliste ab, damit die Bewertung auf Live-Messwerten beruht."
        case .es: return "El modo demo está activado — el análisis se genera en el dispositivo; ningún dato sale de este Mac. Estoy consultando la lista de procesos para basar la evaluación en mediciones en vivo."
        case .fr: return "Le mode démo est activé — l'analyse est générée sur l'appareil ; aucune donnée ne quitte ce Mac. J'interroge la liste des processus pour fonder l'évaluation sur des mesures en direct."
        case .pt: return "O modo demo está ativado — a análise é gerada no dispositivo; nenhum dado sai deste Mac. Estou consultando a lista de processos para basear a avaliação em medições ao vivo."
        }
    }

    private var followUp: String {
        switch AILocale.language {
        case .tr: return "Demo modu tek atımlık analiz üretir, takip sorusu değerlendiremez. Canlı bir sohbet için Ayarlar → Derin analiz bölümünden gerçek bir sağlayıcı seç; \"Raporu kopyala\" butonu tam teşhis metnini verir, onu istediğin modele yapıştırabilirsin."
        case .en: return "Demo mode produces a one-shot analysis and can't evaluate follow-up questions. For a live conversation pick a real provider in Settings → Deep analysis; the \"Copy report\" button gives you the full diagnostic text to paste into any model."
        case .de: return "Der Demo-Modus erstellt eine einmalige Analyse und kann keine Folgefragen beantworten. Für ein Live-Gespräch wähle unter Einstellungen → Tiefenanalyse einen echten Anbieter; die Schaltfläche \"Bericht kopieren\" liefert den vollständigen Diagnosetext, den du in ein beliebiges Modell einfügen kannst."
        case .es: return "El modo demo genera un análisis único y no puede responder preguntas de seguimiento. Para una conversación en vivo, elige un proveedor real en Ajustes → Análisis profundo; el botón \"Copiar informe\" te da el texto de diagnóstico completo para pegarlo en cualquier modelo."
        case .fr: return "Le mode démo produit une analyse ponctuelle et ne peut pas répondre aux questions de suivi. Pour une conversation en direct, choisissez un vrai fournisseur dans Réglages → Analyse approfondie ; le bouton \"Copier le rapport\" vous donne le texte de diagnostic complet à coller dans n'importe quel modèle."
        case .pt: return "O modo demo gera uma análise única e não consegue responder perguntas de acompanhamento. Para uma conversa ao vivo, escolha um provedor real em Ajustes → Análise profunda; o botão \"Copiar relatório\" fornece o texto de diagnóstico completo para colar em qualquer modelo."
        }
    }

    private var emptyList: String {
        switch AILocale.language {
        case .tr: return "- Liste boş — ölçüm henüz olgunlaşmamış."
        case .en: return "- The list is empty — measurements haven't matured yet."
        case .de: return "- Die Liste ist leer — es liegen noch nicht genug Messwerte vor."
        case .es: return "- La lista está vacía — las mediciones aún no han madurado."
        case .fr: return "- La liste est vide — les mesures ne sont pas encore suffisantes."
        case .pt: return "- A lista está vazia — as medições ainda não amadureceram."
        }
    }

    /// Satır şablonu: ad, CPU (zaten "%84 CPU" biçiminde — ayrıca "CPU"
    /// yazma), bellek, PID.
    private var rowTemplate: String {
        switch AILocale.language {
        case .tr: return "- %@: %@, %@ bellek (PID %@)"
        case .en: return "- %@: %@, %@ memory (PID %@)"
        case .de: return "- %@: %@, %@ Speicher (PID %@)"
        case .es: return "- %@: %@, %@ de memoria (PID %@)"
        case .fr: return "- %@ : %@, %@ de mémoire (PID %@)"
        case .pt: return "- %@: %@, %@ de memória (PID %@)"
        }
    }

    private var analysisTemplate: String {
        switch AILocale.language {
        case .tr: return """
            Demo analizi (cihaz üzerinde üretildi; hiçbir veri Mac'ten çıkmadı).

            Şu an en çok tüketenler:
            %@

            Değerlendirme:
            - Listenin tepesindeki proses, fan/ısınma ve pil tüketiminin ilk şüphelisidir; yük süreklilik arz ediyorsa Activity Monitor'de izleyin.
            - Bellek sütunu toplam RAM'e yaklaşıyorsa swap baskısı oluşabilir; paneldeki bellek uyarısı bunu ayrıca izler.
            - Tek anlık görüntüyle kesin hüküm verilmez; gerçek sağlayıcıda model güncel sayıları araçlarıyla kendisi doğrular.

            Bu mod takip sorusu yanıtlayamaz. Gerçek bir sağlayıcı (Gemini, Claude, OpenAI veya yerel Ollama/LM Studio) seçildiğinde rapor canlı modele gider ve sohbet devam eder.
            """
        case .en: return """
            Demo analysis (generated on-device; no data left this Mac).

            Top consumers right now:
            %@

            Assessment:
            - The process at the top of the list is the first suspect for fan noise, heat and battery drain; if the load is sustained, watch it in Activity Monitor.
            - If the memory column approaches total RAM, swap pressure can build; the panel's memory alert tracks that separately.
            - A single snapshot never justifies a hard verdict; with a real provider the model re-checks current numbers via its tools.

            This mode can't answer follow-up questions. Pick a real provider (Gemini, Claude, OpenAI or local Ollama/LM Studio) and the report goes to a live model, continuing the conversation.
            """
        case .de: return """
            Demo-Analyse (auf dem Gerät erzeugt; keine Daten haben diesen Mac verlassen).

            Größte Verbraucher im Moment:
            %@

            Bewertung:
            - Der Prozess oben in der Liste ist der erste Verdächtige für Lüftergeräusch, Wärme und Batterieverbrauch; hält die Last an, beobachte ihn in der Aktivitätsanzeige.
            - Nähert sich die Speicherspalte dem gesamten RAM, kann Swap-Druck entstehen; die Speicherwarnung im Panel überwacht das separat.
            - Eine einzelne Momentaufnahme rechtfertigt kein endgültiges Urteil; mit einem echten Anbieter prüft das Modell die aktuellen Werte selbst über seine Werkzeuge.

            Dieser Modus kann keine Folgefragen beantworten. Wähle einen echten Anbieter (Gemini, Claude, OpenAI oder lokal Ollama/LM Studio), dann geht der Bericht an ein Live-Modell und das Gespräch geht weiter.
            """
        case .es: return """
            Análisis demo (generado en el dispositivo; ningún dato salió de este Mac).

            Mayores consumidores ahora mismo:
            %@

            Evaluación:
            - El proceso en lo alto de la lista es el primer sospechoso del ruido del ventilador, el calor y el consumo de batería; si la carga se mantiene, vigílalo en Monitor de Actividad.
            - Si la columna de memoria se acerca a la RAM total, puede acumularse presión de swap; la alerta de memoria del panel lo vigila por separado.
            - Una sola instantánea nunca justifica un veredicto firme; con un proveedor real, el modelo vuelve a comprobar las cifras actuales con sus herramientas.

            Este modo no puede responder preguntas de seguimiento. Elige un proveedor real (Gemini, Claude, OpenAI u Ollama/LM Studio en local) y el informe irá a un modelo en vivo para continuar la conversación.
            """
        case .fr: return """
            Analyse démo (générée sur l'appareil ; aucune donnée n'a quitté ce Mac).

            Plus gros consommateurs en ce moment :
            %@

            Évaluation :
            - Le processus en tête de liste est le premier suspect pour le bruit du ventilateur, la chaleur et la décharge de la batterie ; si la charge persiste, surveillez-le dans Moniteur d'activité.
            - Si la colonne mémoire approche la RAM totale, une pression de swap peut s'installer ; l'alerte mémoire du panneau la surveille séparément.
            - Un seul instantané ne justifie jamais un verdict définitif ; avec un vrai fournisseur, le modèle revérifie lui-même les chiffres actuels grâce à ses outils.

            Ce mode ne peut pas répondre aux questions de suivi. Choisissez un vrai fournisseur (Gemini, Claude, OpenAI ou Ollama/LM Studio en local) : le rapport est alors envoyé à un modèle en direct et la conversation continue.
            """
        case .pt: return """
            Análise demo (gerada no dispositivo; nenhum dado saiu deste Mac).

            Maiores consumidores agora:
            %@

            Avaliação:
            - O processo no topo da lista é o primeiro suspeito do ruído da ventoinha, do calor e do consumo de bateria; se a carga continuar, acompanhe-o no Monitor de Atividade.
            - Se a coluna de memória se aproximar da RAM total, pode surgir pressão de swap; o alerta de memória do painel monitora isso separadamente.
            - Um único instantâneo nunca justifica um veredito definitivo; com um provedor real, o modelo verifica novamente os números atuais com suas ferramentas.

            Este modo não responde perguntas de acompanhamento. Escolha um provedor real (Gemini, Claude, OpenAI ou Ollama/LM Studio local) e o relatório vai para um modelo ao vivo, continuando a conversa.
            """
        }
    }

    /// Araç sonucundaki gerçek proses satırlarını yoruma katar.
    private func analysis(from toolContent: String) -> String {
        let rows = parseCPURows(toolContent)
        let list: String
        if rows.isEmpty {
            list = emptyList
        } else {
            let template = rowTemplate
            list = rows.map { row in
                String(format: template, row.name, row.cpu, row.mem, row.pid)
            }
            .joined(separator: "\n")
        }
        return String(format: analysisTemplate, list)
    }

    // MARK: - Araç çıktısı ayrıştırma

    private struct Row {
        let name: String
        let cpu: String
        let mem: String
        let pid: String
    }

    /// `list_processes` çıktısındaki CPU satırları:
    /// "- ad · %12 CPU · 1,2 GB · PID 34" — bellek satırları 3 parçalıdır,
    /// burası 4 parça + "CPU" içeren ikinci parça ister.
    private func parseCPURows(_ content: String) -> [Row] {
        var rows: [Row] = []
        for line in content.split(separator: "\n") where line.hasPrefix("- ") {
            let parts = line.dropFirst(2)
                .split(separator: "·")
                .map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count == 4,
                  parts[1].contains("CPU"),
                  parts[3].hasPrefix("PID ")
            else { continue }
            rows.append(Row(name: parts[0], cpu: parts[1], mem: parts[2],
                            pid: String(parts[3].dropFirst(4))))
            if rows.count == 3 { break }
        }
        return rows
    }
}

#endif
