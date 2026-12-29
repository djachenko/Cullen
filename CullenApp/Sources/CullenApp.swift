import CullenModule
import SwiftUI

@main
struct CullenApp: App {
    @State private var module = CullenModule()

    var body: some Scene {
        WindowGroup {
            module.rootView()
        }
    }
}
