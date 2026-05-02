/**
 * @description Main orchestration service for test drive booking operations.
 *              Coordinates customer lookup, dealer assignment, vehicle selection, and booking creation.
 * @author Salesforce
 * @date 2026
 */
public with sharing class TestDriveBookingService {
    
    /**
     * @description Custom exception for test drive booking operations
     */
    public class TestDriveBookingException extends Exception {}
    
    /**
     * @description Request wrapper for creating a test drive booking
     */
    public class BookingRequest {
        public String mobileNumber { get; set; }
        public String customerName { get; set; }
        public String vehicleModel { get; set; }
        public DateTime preferredDateTime { get; set; }
        public String zipcode { get; set; }
    }
    
    /**
     * @description Result wrapper for test drive booking operations
     */
    public class BookingResult {
        public Boolean success { get; set; }
        public String message { get; set; }
        public Id bookingId { get; set; }
        public String confirmationNumber { get; set; }
        public Id customerId { get; set; }
        public String customerType { get; set; }
        public Id dealerId { get; set; }
        public String dealerName { get; set; }
        public String dealerAddress { get; set; }
        public String dealerPhone { get; set; }
        public Id vehicleId { get; set; }
        public String vehicleModel { get; set; }
        public DateTime scheduledDateTime { get; set; }
        
        public BookingResult() {
            this.success = false;
        }
    }
    
    /**
     * @description Creates a complete test drive booking
     * @param request BookingRequest containing all booking details
     * @return BookingResult with booking confirmation details
     * @throws TestDriveBookingException if booking fails
     * @example
     * TestDriveBookingService.BookingRequest req = new TestDriveBookingService.BookingRequest();
     * req.mobileNumber = '9876543210';
     * req.vehicleModel = 'Tesla Model 3';
     * req.preferredDateTime = DateTime.now().addDays(2);
     * req.zipcode = '411014';
     * BookingResult result = TestDriveBookingService.createBooking(req);
     */
    public static BookingResult createBooking(BookingRequest request) {
        BookingResult result = new BookingResult();
        
        // Validate request
        if (request == null) {
            throw new TestDriveBookingException('Booking request cannot be null');
        }
        
        if (String.isBlank(request.mobileNumber)) {
            throw new TestDriveBookingException('Mobile number is required');
        }
        
        if (String.isBlank(request.vehicleModel)) {
            throw new TestDriveBookingException('Vehicle model is required');
        }
        
        if (request.preferredDateTime == null) {
            throw new TestDriveBookingException('Preferred date/time is required');
        }
        
        try {
            // Step 1: Find or create customer
            CustomerLookupService.CustomerResult customer = 
                CustomerLookupService.findCustomerByMobile(request.mobileNumber);
            
            Id customerId;
            String customerType;
            String customerZipcode = request.zipcode;
            
            if (customer != null && customer.isExisting) {
                // Existing customer
                customerId = customer.customerId;
                customerType = customer.customerType;
                
                // Use existing zipcode if not provided
                if (String.isBlank(customerZipcode) && String.isNotBlank(customer.zipcode)) {
                    customerZipcode = customer.zipcode;
                }
            } else {
                // New customer - create Lead
                if (String.isBlank(request.customerName)) {
                    throw new TestDriveBookingException('Customer name is required for new bookings');
                }
                
                if (String.isBlank(customerZipcode)) {
                    throw new TestDriveBookingException('Zipcode is required for new bookings');
                }
                
                customerId = CustomerLookupService.createLead(
                    request.customerName,
                    request.mobileNumber,
                    customerZipcode
                );
                customerType = 'Lead';
            }
            
            // Step 2: Find dealer by zipcode
            if (String.isBlank(customerZipcode)) {
                throw new TestDriveBookingException('Zipcode is required to find dealer location');
            }
            
            DealerLocationService.DealerResult dealer = 
                DealerLocationService.findDealerByZipcode(customerZipcode);
            
            // Step 3: Validate date/time
            DateTimeValidationService.ValidationResult validation = 
                DateTimeValidationService.validateDateTime(request.preferredDateTime, dealer.dealerId);
            
            if (!validation.isValid) {
                result.success = false;
                result.message = validation.message;
                return result;
            }
            
            // Step 4: Find vehicle at dealer
            VehicleInventoryService.VehicleInfo vehicle = 
                VehicleInventoryService.findVehicleByModel(dealer.dealerId, request.vehicleModel);
            
            // Step 5: Get Zipcode record Id
            List<Zipcode__c> zipcodes = [
                SELECT Id
                FROM Zipcode__c
                WHERE Name = :customerZipcode
                WITH USER_MODE
                LIMIT 1
            ];
            
            Id zipcodeId = !zipcodes.isEmpty() ? zipcodes[0].Id : null;
            
            // Step 6: Create Test Drive record
            Test_Drive__c testDrive = new Test_Drive__c(
                Customer__c = customerId,
                Dealer__c = dealer.dealerId,
                Vehicle__c = vehicle?.vehicleId,
                Mobile_Number__c = Decimal.valueOf(request.mobileNumber.replaceAll('[^0-9]', '')),
                Model__c = request.vehicleModel,
                Test_Drive_Date_Time__c = request.preferredDateTime,
                Zipcode__c = zipcodeId,
                Zip_Code__c = customerZipcode,
                Status__c = 'Scheduled',
                Preferred_Communication_Channel__c = 'WhatsApp'
            );
            
            insert as user testDrive;
            
            // Query back the created record to get auto-generated name
            Test_Drive__c createdTestDrive = [
                SELECT Id, Name
                FROM Test_Drive__c
                WHERE Id = :testDrive.Id
                WITH USER_MODE
                LIMIT 1
            ];
            
            // Build result
            result.success = true;
            result.message = 'Test drive booked successfully!';
            result.bookingId = testDrive.Id;
            result.confirmationNumber = createdTestDrive.Name;
            result.customerId = customerId;
            result.customerType = customerType;
            result.dealerId = dealer.dealerId;
            result.dealerName = dealer.dealerName;
            result.dealerAddress = buildFullAddress(dealer);
            result.dealerPhone = dealer.phone;
            result.vehicleId = vehicle?.vehicleId;
            result.vehicleModel = request.vehicleModel;
            result.scheduledDateTime = request.preferredDateTime;
            
            return result;
            
        } catch (CustomerLookupService.CustomerLookupException e) {
            throw new TestDriveBookingException('Customer lookup failed: ' + e.getMessage(), e);
        } catch (DealerLocationService.DealerLocationException e) {
            throw new TestDriveBookingException('Dealer lookup failed: ' + e.getMessage(), e);
        } catch (DmlException e) {
            throw new TestDriveBookingException('Failed to create booking: ' + e.getMessage(), e);
        }
    }
    
    /**
     * @description Gets details of an existing test drive booking
     * @param bookingId The Id of the Test_Drive__c record
     * @return BookingResult with booking details
     * @throws TestDriveBookingException if booking not found
     * @example
     * BookingResult details = TestDriveBookingService.getBookingDetails(bookingId);
     */
    public static BookingResult getBookingDetails(Id bookingId) {
        if (bookingId == null) {
            throw new TestDriveBookingException('Booking Id cannot be null');
        }
        
        List<Test_Drive__c> bookings = [
            SELECT Id, Name, Customer__c, Dealer__c, Vehicle__c, Mobile_Number__c,
                   Model__c, Test_Drive_Date_Time__c, Status__c, Zipcode__c,
                   Dealer__r.Name, Dealer__r.BillingStreet, Dealer__r.BillingCity,
                   Dealer__r.BillingState, Dealer__r.BillingPostalCode, Dealer__r.Phone
            FROM Test_Drive__c
            WHERE Id = :bookingId
            WITH USER_MODE
            LIMIT 1
        ];
        
        if (bookings.isEmpty()) {
            throw new TestDriveBookingException('Booking not found');
        }
        
        Test_Drive__c booking = bookings[0];
        
        BookingResult result = new BookingResult();
        result.success = true;
        result.bookingId = booking.Id;
        result.confirmationNumber = booking.Name;
        result.customerId = booking.Customer__c;
        result.dealerId = booking.Dealer__c;
        result.dealerName = booking.Dealer__r.Name;
        result.dealerAddress = buildAddress(
            booking.Dealer__r.BillingStreet,
            booking.Dealer__r.BillingCity,
            booking.Dealer__r.BillingState,
            booking.Dealer__r.BillingPostalCode
        );
        result.dealerPhone = booking.Dealer__r.Phone;
        result.vehicleId = booking.Vehicle__c;
        result.vehicleModel = booking.Model__c;
        result.scheduledDateTime = booking.Test_Drive_Date_Time__c;
        result.message = 'Status: ' + booking.Status__c;
        
        return result;
    }
    
    /**
     * @description Cancels a test drive booking
     * @param bookingId The Id of the Test_Drive__c record to cancel
     * @return BookingResult with cancellation confirmation
     * @throws TestDriveBookingException if cancellation fails
     * @example
     * BookingResult result = TestDriveBookingService.cancelBooking(bookingId);
     */
    public static BookingResult cancelBooking(Id bookingId) {
        if (bookingId == null) {
            throw new TestDriveBookingException('Booking Id cannot be null');
        }
        
        List<Test_Drive__c> bookings = [
            SELECT Id, Name, Status__c
            FROM Test_Drive__c
            WHERE Id = :bookingId
            WITH USER_MODE
            LIMIT 1
        ];
        
        if (bookings.isEmpty()) {
            throw new TestDriveBookingException('Booking not found');
        }
        
        Test_Drive__c booking = bookings[0];
        
        if (booking.Status__c == 'Cancelled') {
            throw new TestDriveBookingException('Booking is already cancelled');
        }
        
        if (booking.Status__c == 'Completed') {
            throw new TestDriveBookingException('Cannot cancel a completed test drive');
        }
        
        try {
            booking.Status__c = 'Cancelled';
            update as user booking;
            
            BookingResult result = new BookingResult();
            result.success = true;
            result.message = 'Test drive cancelled successfully';
            result.bookingId = booking.Id;
            result.confirmationNumber = booking.Name;
            
            return result;
            
        } catch (DmlException e) {
            throw new TestDriveBookingException('Failed to cancel booking: ' + e.getMessage(), e);
        }
    }
    
    /**
     * @description Builds a full address string from dealer result
     * @param dealer The dealer result object
     * @return Formatted address string
     */
    private static String buildFullAddress(DealerLocationService.DealerResult dealer) {
        return buildAddress(dealer.address, dealer.city, dealer.state, dealer.zipcode);
    }
    
    /**
     * @description Builds an address string from components
     * @param street Street address
     * @param city City
     * @param state State
     * @param zipcode Zipcode
     * @return Formatted address string
     */
    private static String buildAddress(String street, String city, String state, String zipcode) {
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
        if (String.isNotBlank(zipcode)) {
            parts.add(zipcode);
        }
        
        return String.join(parts, ', ');
    }
}