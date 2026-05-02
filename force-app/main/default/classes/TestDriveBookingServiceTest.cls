/**
 * @description Test class for TestDriveBookingService
 * @author Salesforce
 * @date 2026
 */
@isTest
private class TestDriveBookingServiceTest {
    
    @TestSetup
    static void setupTestData() {
        // Create Zipcodes
        List<Zipcode__c> zipcodes = TestDataFactory.createZipcodes(3, true);
        
        // Create Dealer Accounts
        List<Account> dealers = TestDataFactory.createDealerAccounts(3, true);
        
        // Create Zipcode-Dealer Mappings
        TestDataFactory.createZipcodeDealerMappings(zipcodes, dealers, true);
        
        // Create Vehicles
        TestDataFactory.createVehicles(dealers, 2, true);
        
        // Create test Leads
        TestDataFactory.createLeads(3, true);
    }
    
    // ─── createBooking Tests ─────────────────────────────────────────────────
    
    @isTest
    static void shouldCreateBooking_WhenExistingCustomer() {
        // Given
        Lead testLead = [SELECT Id, MobilePhone, PostalCode FROM Lead LIMIT 1];
        Vehicle testVehicle = [SELECT Id, ModelName FROM Vehicle LIMIT 1];
        
        TestDriveBookingService.BookingRequest request = new TestDriveBookingService.BookingRequest();
        request.mobileNumber = testLead.MobilePhone;
        request.vehicleModel = testVehicle.ModelName;
        request.preferredDateTime = DateTime.now().addDays(3);
        
        // When
        Test.startTest();
        TestDriveBookingService.BookingResult result = TestDriveBookingService.createBooking(request);
        Test.stopTest();
        
        // Then
        Assert.isTrue(result.success, 'Booking should be successful');
        Assert.isNotNull(result.bookingId, 'Booking Id should not be null');
        Assert.areEqual(testLead.Id, result.customerId, 'Customer should match Lead');
        Assert.areEqual('Lead', result.customerType, 'Customer type should be Lead');
    }
    
    @isTest
    static void shouldCreateBooking_WhenNewCustomer() {
        // Given
        Zipcode__c testZipcode = [SELECT Id, Name FROM Zipcode__c LIMIT 1];
        Vehicle testVehicle = [SELECT Id, ModelName FROM Vehicle LIMIT 1];
        
        TestDriveBookingService.BookingRequest request = new TestDriveBookingService.BookingRequest();
        request.mobileNumber = '8888888888';
        request.customerName = 'New Customer';
        request.vehicleModel = testVehicle.ModelName;
        request.preferredDateTime = DateTime.now().addDays(3);
        request.zipcode = testZipcode.Name;
        
        // When
        Test.startTest();
        TestDriveBookingService.BookingResult result = TestDriveBookingService.createBooking(request);
        Test.stopTest();
        
        // Then
        Assert.isTrue(result.success, 'Booking should be successful');
        Assert.isNotNull(result.customerId, 'Customer Id should not be null');
        Assert.areEqual('Lead', result.customerType, 'Should create Lead for new customer');
    }
    
    @isTest
    static void shouldThrowException_WhenRequestIsNull() {
        // When/Then
        Test.startTest();
        try {
            TestDriveBookingService.createBooking(null);
            Assert.fail('Expected TestDriveBookingException to be thrown');
        } catch (TestDriveBookingService.TestDriveBookingException e) {
            Assert.isTrue(
                e.getMessage().contains('cannot be null'),
                'Exception message should indicate null request'
            );
        }
        Test.stopTest();
    }
}