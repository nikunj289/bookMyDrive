/**
 * @description Service class for sending WhatsApp notifications for test drive bookings.
 *              Integrates with Twilio WhatsApp API for confirmations and reminders.
 * @author Salesforce
 * @date 2026
 */
public with sharing class WhatsAppNotificationService {
    
    /**
     * @description Custom exception for WhatsApp notification operations
     */
    public class WhatsAppNotificationException extends Exception {}
    
    /**
     * @description Sends booking confirmation via WhatsApp
     * @param testDriveId The Id of the Test_Drive__c record
     * @return Boolean indicating success
     * @throws WhatsAppNotificationException if sending fails
     * @example
     * Boolean sent = WhatsAppNotificationService.sendBookingConfirmation(testDriveId);
     */
    public static Boolean sendBookingConfirmation(Id testDriveId) {
        if (testDriveId == null) {
            throw new WhatsAppNotificationException('Test Drive Id cannot be null');
        }
        
        // Query booking details
        List<Test_Drive__c> bookings = [
            SELECT Id, Name, Mobile_Number__c, Model__c, Test_Drive_Date_Time__c,
                   Dealer__r.Name, Dealer__r.BillingStreet, Dealer__r.BillingCity,
                   Dealer__r.BillingState, Dealer__r.Phone
            FROM Test_Drive__c
            WHERE Id = :testDriveId
            WITH USER_MODE
            LIMIT 1
        ];
        
        if (bookings.isEmpty()) {
            throw new WhatsAppNotificationException('Test Drive booking not found');
        }
        
        Test_Drive__c booking = bookings[0];
        
        // Build confirmation message
        String message = buildConfirmationMessage(booking);
        
        // Get mobile number
        String mobileNumber = String.valueOf(booking.Mobile_Number__c);
        if (String.isBlank(mobileNumber)) {
            throw new WhatsAppNotificationException('Mobile number is missing');
        }
        
        // Send WhatsApp message via Twilio
        return sendWhatsAppMessage(mobileNumber, message);
    }
    
    /**
     * @description Sends a reminder for upcoming test drive
     * @param testDriveId The Id of the Test_Drive__c record
     * @return Boolean indicating success
     * @example
     * Boolean sent = WhatsAppNotificationService.sendReminder(testDriveId);
     */
    public static Boolean sendReminder(Id testDriveId) {
        if (testDriveId == null) {
            throw new WhatsAppNotificationException('Test Drive Id cannot be null');
        }
        
        List<Test_Drive__c> bookings = [
            SELECT Id, Name, Mobile_Number__c, Model__c, Test_Drive_Date_Time__c,
                   Dealer__r.Name, Dealer__r.Phone
            FROM Test_Drive__c
            WHERE Id = :testDriveId
            AND Status__c = 'Scheduled'
            WITH USER_MODE
            LIMIT 1
        ];
        
        if (bookings.isEmpty()) {
            return false;
        }
        
        Test_Drive__c booking = bookings[0];
        
        // Build reminder message
        String message = buildReminderMessage(booking);
        
        String mobileNumber = String.valueOf(booking.Mobile_Number__c);
        if (String.isBlank(mobileNumber)) {
            return false;
        }
        
        return sendWhatsAppMessage(mobileNumber, message);
    }
    
    /**
     * @description Sends cancellation notification via WhatsApp
     * @param testDriveId The Id of the cancelled Test_Drive__c record
     * @return Boolean indicating success
     * @example
     * Boolean sent = WhatsAppNotificationService.sendCancellationNotification(testDriveId);
     */
    public static Boolean sendCancellationNotification(Id testDriveId) {
        if (testDriveId == null) {
            throw new WhatsAppNotificationException('Test Drive Id cannot be null');
        }
        
        List<Test_Drive__c> bookings = [
            SELECT Id, Name, Mobile_Number__c, Model__c, Test_Drive_Date_Time__c
            FROM Test_Drive__c
            WHERE Id = :testDriveId
            WITH USER_MODE
            LIMIT 1
        ];
        
        if (bookings.isEmpty()) {
            return false;
        }
        
        Test_Drive__c booking = bookings[0];
        
        String message = buildCancellationMessage(booking);
        
        String mobileNumber = String.valueOf(booking.Mobile_Number__c);
        if (String.isBlank(mobileNumber)) {
            return false;
        }
        
        return sendWhatsAppMessage(mobileNumber, message);
    }
    
    /**
     * @description Builds confirmation message text
     * @param booking The Test_Drive__c record
     * @return Formatted confirmation message
     */
    private static String buildConfirmationMessage(Test_Drive__c booking) {
        String dateTimeStr = formatDateTime(booking.Test_Drive_Date_Time__c);
        
        String address = buildAddress(
            booking.Dealer__r.BillingStreet,
            booking.Dealer__r.BillingCity,
            booking.Dealer__r.BillingState
        );
        
        return '✅ *Test Drive Confirmed!*\n\n' +
               '*Booking ID:* ' + booking.Name + '\n' +
               '*Vehicle:* ' + booking.Model__c + '\n' +
               '*Date & Time:* ' + dateTimeStr + '\n' +
               '*Dealer:* ' + booking.Dealer__r.Name + '\n' +
               '*Location:* ' + address + '\n' +
               '*Contact:* ' + (String.isNotBlank(booking.Dealer__r.Phone) ? booking.Dealer__r.Phone : 'N/A') + '\n\n' +
               'See you soon! 🚗';
    }
    
    /**
     * @description Builds reminder message text
     * @param booking The Test_Drive__c record
     * @return Formatted reminder message
     */
    private static String buildReminderMessage(Test_Drive__c booking) {
        String dateTimeStr = formatDateTime(booking.Test_Drive_Date_Time__c);
        
        return '🔔 *Test Drive Reminder*\n\n' +
               'Your test drive is scheduled for tomorrow!\n\n' +
               '*Booking ID:* ' + booking.Name + '\n' +
               '*Vehicle:* ' + booking.Model__c + '\n' +
               '*Date & Time:* ' + dateTimeStr + '\n' +
               '*Dealer:* ' + booking.Dealer__r.Name + '\n\n' +
               'Looking forward to seeing you! 🚗';
    }
    
    /**
     * @description Builds cancellation message text
     * @param booking The Test_Drive__c record
     * @return Formatted cancellation message
     */
    private static String buildCancellationMessage(Test_Drive__c booking) {
        return '❌ *Test Drive Cancelled*\n\n' +
               'Your test drive booking has been cancelled.\n\n' +
               '*Booking ID:* ' + booking.Name + '\n' +
               '*Vehicle:* ' + booking.Model__c + '\n\n' +
               'Feel free to book again anytime!';
    }
    
    /**
     * @description Sends WhatsApp message via Twilio API
     * @param mobileNumber The recipient mobile number
     * @param message The message text to send
     * @return Boolean indicating success
     */
    private static Boolean sendWhatsAppMessage(String mobileNumber, String message) {
        try {
            // Normalize mobile number
            String normalizedMobile = mobileNumber.replaceAll('[^0-9]', '');
            if (normalizedMobile.length() > 10) {
                normalizedMobile = normalizedMobile.right(10);
            }
            
            // Build WhatsApp number with country code
            String whatsappNumber = '+91' + normalizedMobile; // India country code
            
            Http http = new Http();
            HttpRequest req = new HttpRequest();
            
            // Use Named Credential for Twilio
            req.setEndpoint('callout:Twilio_WhatsApp_API');
            req.setMethod('POST');
            req.setHeader('Content-Type', 'application/x-www-form-urlencoded');
            
            // Build request body
            String body = 
                'To=whatsapp:' + EncodingUtil.urlEncode(whatsappNumber, 'UTF-8') +
                '&Body=' + EncodingUtil.urlEncode(message, 'UTF-8');
            
            req.setBody(body);
            
            HttpResponse res = http.send(req);
            
            if (res.getStatusCode() >= 200 && res.getStatusCode() < 300) {
                return true;
            } else {
                System.debug('WhatsApp send failed: ' + res.getStatusCode() + ' - ' + res.getBody());
                return false;
            }
            
        } catch (Exception e) {
            System.debug('WhatsApp notification error: ' + e.getMessage());
            return false;
        }
    }
    
    /**
     * @description Formats DateTime for display
     * @param dt The DateTime to format
     * @return Formatted date/time string
     */
    private static String formatDateTime(DateTime dt) {
        if (dt == null) {
            return 'N/A';
        }
        
        return dt.format('EEEE, MMMM d, yyyy \'at\' h:mm a');
    }
    
    /**
     * @description Builds address string from components
     * @param street Street address
     * @param city City
     * @param state State
     * @return Formatted address string
     */
    private static String buildAddress(String street, String city, String state) {
        List<String> parts = new List<String>();
        
        if (String.isNotBlank(street)) {
            parts.add(street);
        }
        if (String.isNotBlank(city)) {
            parts.add(city);
        }
        if (String.isNotBlank(state)) {
            parts.add(state);
        }
        
        return parts.isEmpty() ? 'N/A' : String.join(parts, ', ');
    }
}