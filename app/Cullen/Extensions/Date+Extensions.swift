import Foundation

extension Date {
    var backupStamp: String {
        formatted(
            .iso8601
                .dateSeparator(.omitted)
                .timeSeparator(.omitted)
        )
    }
}
