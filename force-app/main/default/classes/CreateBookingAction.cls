/**
 * @description Invocable action to create a complete test drive booking
 * @author Salesforce
 * @date 2026
 */
public with sharing class CreateBookingAction {
    
    public class CreateBookingRequest {
        @InvocableVariable(label='Mobile Number' description='Customer mobile number' required=true)
        public String mobileNumber;
        
        @InvocableVariable(label='Customer Name' description='Customer name (required for new customers)')
        public String customerName;
        
        @InvocableVariable(label='Vehicle Model' description='Vehicle model to test drive' required=true)
        public String vehicleModel;
        
        @InvocableVariable(label='Preferred DateTime' description='Preferred date and time' required=true)
        public DateTime preferredDateTime;
        
        @InvocableVariable(label='Zipcode' description='Customer zipcode')
        public String zipcode;
    }
    
    public class CreateBookingResponse {
        @InvocableVariable(label='Success' description='Whether booking was created successfully')
        public Boolean isSuccess;
        
        @InvocableVariable(label='Booking ID' description='Id of created Test_Drive__c record')
        public String bookingId;
        
        @InvocableVariable(label='Confirmation Number' description='Booking confirmation number')
        public String confirmationNumber;
        
        @InvocableVariable(label='Customer ID' description='Id of customer (Lead or Account)')
        public String customerId;
        
        @InvocableVariable(label='Dealer Name' description='Name of assigned dealer')
        public String dealerName;
        
        @InvocableVariable(label='Dealer Address' description='Dealer address')
        public String dealerAddress;
        
        @InvocableVariable(label='Dealer Phone' description='Dealer phone number')
        public String dealerPhone;
        
        @InvocableVariable(label='Message' description='Success or error message')
        public String message;
        
        @InvocableVariable(label='Error Type' description='Type of error that occurred')
        public String errorType;
    }
    
    @InvocableMethod(
        label='Create Test Drive Booking'
        description='Creates a complete test drive booking with all validations'
        category='Test Drive Booking'
    )
    public static List<CreateBookingResponse> execute(List<CreateBookingRequest> requests) {
        List<CreateBookingResponse> responses = new List<CreateBookingResponse>();
        
        for (CreateBookingRequest request : requests) {
            CreateBookingResponse response = new CreateBookingResponse();
            response.isSuccess = false;
            
            try {
                TestDriveBookingService.BookingRequest bookingRequest = 
                    new TestDriveBookingService.BookingRequest();
                bookingRequest.mobileNumber = request.mobileNumber;
                bookingRequest.customerName = request.customerName;
                bookingRequest.vehicleModel = request.vehicleModel;
                bookingRequest.preferredDateTime = request.preferredDateTime;
                bookingRequest.zipcode = request.zipcode;
                
                TestDriveBookingService.BookingResult result = 
                    TestDriveBookingService.createBooking(bookingRequest);
                
                response.isSuccess = result.success;
                response.bookingId = result.bookingId;
                response.confirmationNumber = result.confirmationNumber;
                response.customerId = result.customerId;
                response.dealerName = result.dealerName;
                response.dealerAddress = result.dealerAddress;
                response.dealerPhone = result.dealerPhone;
                response.message = result.message;
                
                // Send WhatsApp confirmation
                if (result.success && result.bookingId != null) {
                    WhatsAppNotificationService.sendBookingConfirmation(result.bookingId);
                }
                
            } catch (Exception e) {
                response.isSuccess = false;
                response.message = e.getMessage();
                response.errorType = e.getTypeName();
            }
            
            responses.add(response);
        }
        
        return responses;
    }
}