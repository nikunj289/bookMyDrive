/**
 * @description Test class for CustomerLookupService
 * @author Salesforce
 * @date 2026
 */
@isTest
private class CustomerLookupServiceTest {
    
    @TestSetup
    static void setupTestData() {
        // Create test Leads
        List<Lead> leads = TestDataFactory.createLeads(5, true);
        
        // Create test Person Accounts (note: Person Accounts require RecordType setup in real org)
        // For testing purposes, we'll work with Leads primarily
    }
    
    // ─── findCustomerByMobile Tests ──────────────────────────────────────────
    
    @isTest
    static void shouldFindLead_WhenMobileMatchesLead() {
        // Given
        Lead testLead = [SELECT Id, MobilePhone FROM Lead LIMIT 1];
        
        // When
        Test.startTest();
        CustomerLookupService.CustomerResult result = 
            CustomerLookupService.findCustomerByMobile(testLead.MobilePhone);
        Test.stopTest();
        
        // Then
        Assert.isNotNull(result, 'Result should not be null');
        Assert.areEqual(testLead.Id, result.customerId, 'Customer Id should match Lead Id');
        Assert.areEqual('Lead', result.customerType, 'Customer type should be Lead');
        Assert.isTrue(result.isExisting, 'isExisting should be true');
    }
    
    @isTest
    static void shouldReturnNull_WhenMobileNotFound() {
        // Given
        String nonExistentMobile = '0000000000';
        
        // When
        Test.startTest();
        CustomerLookupService.CustomerResult result = 
            CustomerLookupService.findCustomerByMobile(nonExistentMobile);
        Test.stopTest();
        
        // Then
        Assert.isNull(result, 'Result should be null when mobile not found');
    }
    
    @isTest
    static void shouldNormalizeMobile_WhenMobileHasCountryCode() {
        // Given
        Lead testLead = [SELECT Id, MobilePhone FROM Lead LIMIT 1];
        String mobileWithCountryCode = '+91' + testLead.MobilePhone;
        
        // When
        Test.startTest();
        CustomerLookupService.CustomerResult result = 
            CustomerLookupService.findCustomerByMobile(mobileWithCountryCode);
        Test.stopTest();
        
        // Then
        Assert.isNotNull(result, 'Should find Lead even with country code');
        Assert.areEqual(testLead.Id, result.customerId, 'Should match correct Lead');
    }
    
    @isTest
    static void shouldThrowException_WhenMobileIsBlank() {
        // Given
        String blankMobile = '';
        
        // When/Then
        Test.startTest();
        try {
            CustomerLookupService.findCustomerByMobile(blankMobile);
            Assert.fail('Expected CustomerLookupException to be thrown');
        } catch (CustomerLookupService.CustomerLookupException e) {
            Assert.isTrue(
                e.getMessage().contains('cannot be blank'),
                'Exception message should indicate blank mobile'
            );
        }
        Test.stopTest();
    }
    
    @isTest
    static void shouldThrowException_WhenMobileIsTooShort() {
        // Given
        String shortMobile = '12345';
        
        // When/Then
        Test.startTest();
        try {
            CustomerLookupService.findCustomerByMobile(shortMobile);
            Assert.fail('Expected CustomerLookupException to be thrown');
        } catch (CustomerLookupService.CustomerLookupException e) {
            Assert.isTrue(
                e.getMessage().contains('Invalid mobile number format'),
                'Exception message should indicate invalid format'
            );
        }
        Test.stopTest();
    }
    
    // ─── createLead Tests ────────────────────────────────────────────────────
    
    @isTest
    static void shouldCreateLead_WhenValidInput() {
        // Given
        String lastName = 'TestCustomer';
        String mobile = '9999999999';
        String zipcode = '411014';
        
        // When
        Test.startTest();
        Id leadId = CustomerLookupService.createLead(lastName, mobile, zipcode);
        Test.stopTest();
        
        // Then
        Assert.isNotNull(leadId, 'Lead Id should not be null');
        
        Lead createdLead = [
            SELECT Id, LastName, MobilePhone, PostalCode, Status
            FROM Lead
            WHERE Id = :leadId
        ];
        
        Assert.areEqual(lastName, createdLead.LastName, 'LastName should match');
        Assert.areEqual(mobile, createdLead.MobilePhone, 'Mobile should match');
        Assert.areEqual(zipcode, createdLead.PostalCode, 'Zipcode should match');
        Assert.areEqual('Open - Not Contacted', createdLead.Status, 'Status should be Open - Not Contacted');
    }
    
    @isTest
    static void shouldCreateMultipleLeads_WhenBulkCreate() {
        // Given
        Integer leadCount = 251;
        List<String> lastNames = new List<String>();
        
        for (Integer i = 0; i < leadCount; i++) {
            lastNames.add('BulkCustomer' + i);
        }
        
        // When
        Test.startTest();
        List<Id> leadIds = new List<Id>();
        for (Integer i = 0; i < leadCount; i++) {
            Id leadId = CustomerLookupService.createLead(
                lastNames[i],
                '9000000' + String.valueOf(i).leftPad(3, '0'),
                '411014'
            );
            leadIds.add(leadId);
        }
        Test.stopTest();
        
        // Then
        Assert.areEqual(leadCount, leadIds.size(), 'Should create all Leads');
        
        List<Lead> createdLeads = [SELECT Id FROM Lead WHERE Id IN :leadIds];
        Assert.areEqual(leadCount, createdLeads.size(), 'All Leads should be persisted');
    }
    
    @isTest
    static void shouldThrowException_WhenLastNameIsBlank() {
        // Given
        String blankLastName = '';
        String mobile = '9999999999';
        String zipcode = '411014';
        
        // When/Then
        Test.startTest();
        try {
            CustomerLookupService.createLead(blankLastName, mobile, zipcode);
            Assert.fail('Expected CustomerLookupException to be thrown');
        } catch (CustomerLookupService.CustomerLookupException e) {
            Assert.isTrue(
                e.getMessage().contains('Last name is required'),
                'Exception message should indicate last name required'
            );
        }
        Test.stopTest();
    }
    
    @isTest
    static void shouldThrowException_WhenMobileIsBlankForCreate() {
        // Given
        String lastName = 'TestCustomer';
        String blankMobile = '';
        String zipcode = '411014';
        
        // When/Then
        Test.startTest();
        try {
            CustomerLookupService.createLead(lastName, blankMobile, zipcode);
            Assert.fail('Expected CustomerLookupException to be thrown');
        } catch (CustomerLookupService.CustomerLookupException e) {
            Assert.isTrue(
                e.getMessage().contains('Mobile number is required'),
                'Exception message should indicate mobile required'
            );
        }
        Test.stopTest();
    }
    
    // ─── convertLeadToPersonAccount Tests ────────────────────────────────────
    
    @isTest
    static void shouldConvertLead_WhenLeadIsValid() {
        // Given
        Lead testLead = [SELECT Id FROM Lead WHERE IsConverted = false LIMIT 1];
        
        // When
        Test.startTest();
        Id accountId = CustomerLookupService.convertLeadToPersonAccount(testLead.Id);
        Test.stopTest();
        
        // Then
        Assert.isNotNull(accountId, 'Account Id should not be null');
        
        Lead convertedLead = [SELECT Id, IsConverted, ConvertedAccountId FROM Lead WHERE Id = :testLead.Id];
        Assert.isTrue(convertedLead.IsConverted, 'Lead should be converted');
        Assert.areEqual(accountId, convertedLead.ConvertedAccountId, 'Account Id should match');
    }
    
    @isTest
    static void shouldThrowException_WhenLeadIdIsNull() {
        // Given
        Id nullLeadId = null;
        
        // When/Then
        Test.startTest();
        try {
            CustomerLookupService.convertLeadToPersonAccount(nullLeadId);
            Assert.fail('Expected CustomerLookupException to be thrown');
        } catch (CustomerLookupService.CustomerLookupException e) {
            Assert.isTrue(
                e.getMessage().contains('Lead Id cannot be null'),
                'Exception message should indicate null Lead Id'
            );
        }
        Test.stopTest();
    }
    
    @isTest
    static void shouldThrowException_WhenLeadAlreadyConverted() {
        // Given
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        Id accountId = CustomerLookupService.convertLeadToPersonAccount(testLead.Id);
        
        // When/Then
        Test.startTest();
        try {
            CustomerLookupService.convertLeadToPersonAccount(testLead.Id);
            Assert.fail('Expected CustomerLookupException to be thrown');
        } catch (CustomerLookupService.CustomerLookupException e) {
            Assert.isTrue(
                e.getMessage().contains('already converted'),
                'Exception message should indicate Lead already converted'
            );
        }
        Test.stopTest();
    }
}