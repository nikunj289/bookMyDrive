/**
 * @description Invocable action to find customer by mobile number
 * @author Salesforce
 * @date 2026
 */
public with sharing class FindCustomerAction {
    
    public class FindCustomerRequest {
        @InvocableVariable(label='Mobile Number' description='Customer mobile number' required=true)
        public String mobileNumber;
        
        @InvocableVariable(label='First Name' description='Customer first name for new record creation' required=false)
        public String firstName;
        
        @InvocableVariable(label='Last Name' description='Customer last name for new record creation' required=false)
        public String lastName;
        
        @InvocableVariable(label='Customer Name' description='Customer name for new record creation (legacy)' required=false)
        public String customerName;
        
        @InvocableVariable(label='Zipcode' description='Customer zipcode for new record creation' required=false)
        public String zipcode;
    }
    
    public class FindCustomerResponse {
        @InvocableVariable(label='Success' description='Whether the operation succeeded')
        public Boolean isSuccess;
        
        @InvocableVariable(label='Customer ID' description='Id of the found customer')
        public String customerId;
        
        @InvocableVariable(label='Customer Name' description='Name of the customer')
        public String customerName;
        
        @InvocableVariable(label='Customer Type' description='Lead or Account')
        public String customerType;
        
        @InvocableVariable(label='Is Existing Customer' description='Whether customer already exists')
        public Boolean isExisting;
        
        @InvocableVariable(label='Zipcode' description='Customer zipcode')
        public String zipcode;
        
        @InvocableVariable(label='Error Message' description='Error message if operation failed')
        public String errorMessage;
        
        @InvocableVariable(label='Error Type' description='Type of error that occurred')
        public String errorType;
    }
    
    @InvocableMethod(
        label='Find Customer by Mobile'
        description='Searches for existing customer (Person Account) by mobile number and creates Lead'
        category='Test Drive Booking'
    )
    public static List<FindCustomerResponse> execute(List<FindCustomerRequest> requests) {
        List<FindCustomerResponse> responses = new List<FindCustomerResponse>();
        
        for (FindCustomerRequest request : requests) {
            FindCustomerResponse response = new FindCustomerResponse();
            response.isSuccess = false;
            
            try {
                // Use the new findOrCreateCustomerByMobile method if firstName/lastName provided
                if (String.isNotBlank(request.firstName) || String.isNotBlank(request.lastName)) {
                    Account customerAccount = CustomerLookupService.findOrCreateCustomerByMobile(
                        request.mobileNumber,
                        request.firstName,
                        request.lastName
                    );
                    
                    response.isSuccess = true;
                    response.customerId = customerAccount.Id;
                    response.customerName = customerAccount.FirstName + ' ' + customerAccount.LastName;
                    //response.customerType = 'Account';
                    response.isExisting = true; // Will be set correctly by service
                    
                } else {
                    // Fall back to legacy method if only customerName provided
                    CustomerLookupService.CustomerResult result = 
                        CustomerLookupService.findCustomerByMobile(
                            request.mobileNumber,
                            request.customerName,
                            request.zipcode
                        );
                    
                    if (result != null) {
                        response.isSuccess = true;
                        response.customerId = result.customerId;
                        response.customerName = result.customerName;
                        //response.customerType = result.customerType;
                        response.isExisting = result.isExisting;
                        response.zipcode = result.zipcode;
                    } else {
                        response.isSuccess = false;
                        response.errorMessage = 'Failed to find or create customer';
                    }
                }
                
            } catch (Exception e) {
                response.isSuccess = false;
                response.errorMessage = e.getMessage();
                response.errorType = e.getTypeName();
            }
            
            responses.add(response);
        }
        
        return responses;
    }
}