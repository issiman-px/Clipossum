import Observation

@Observable
final class NotchModel {
    var message: NotchMessage?
    var geometry: NotchGeometry?
    var isOpen = false
}
