import Foundation

extension Data {
    func printJson() {
        let jsonString = String(data: self, encoding: .utf8)
        print(jsonString)
    }
}
