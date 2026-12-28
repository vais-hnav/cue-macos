import Foundation
@main struct Trials {
    static func main() async throws {
        let docs = ["Stay confirmed. You are all set for your upcoming trip to Paris. Check-in on 4 April. 1 queen room. Grand Hotel.", "Receipt for lunch, Total €42, paid by card. Danke", "hello world", "We have received your application, we will review shortly.", "Are you available to chat with the hiring manager on Tuesday?", "Your flight to Berlin has been cancelled.", "Reservation confirmed. KL 1101 • AMS → BER. Boarding 08:15 at gate D1. Seat 12A.", "Your shipment is now available for collection at Locker 382. Bring your PIN.","Save 30% on your next flight, book today!", "Your invoice from Stripe is ready. Please pay EUR 90 by Friday.", "Please find attached your train ticket. ICE Berlin to Munich. Seat 12 has been reserved.", "We are delighted to invite you to a first interview for the developer position.", "THE DAILY TABLE\nLunch receipt\nMushroom risotto 14.00\nTotal paid €14.00", "Your parcel has shipped and is in transit.", "Your flight to Lisbon is confirmed. BER to LIS, flight CU 802. Booking reference CK829L."]
        let expected = [-1,3,-1,-1,2,-1,0,1,-1,-1,-1,2,3,-1,0]
        let conditions = Cue.starters.map(\.condition)
        var correct = 0
        for (i,s) in docs.enumerated() {
            do {
            let v = try await Matcher.classify(s,conditions:conditions)
            let result = conditions.firstIndex(of:v.matches.first ?? "") ?? -1
            if result == expected[i] { correct += 1 }
            else {print("Miss",s,v)}
            } catch {print("Error",s,error)}
        }
        print("Starter cases: \(correct) of \(docs.count) correct")
        let hotel = "A hotel reservation is confirmed"
        for text in [docs[0],"Your reservation at Hotel Paradiso is confirmed. One double room, breakfast included.",docs[1],docs[7]] {
            do {
            let v = try await Matcher.classify(text, conditions:[hotel]+conditions)
            print(text.prefix(25),v.matches)
            } catch {print("Error",text,error)}
        }
    }
}
