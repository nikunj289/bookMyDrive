/**
 * @description Invocable action to get available vehicles at a dealer
 * @author Salesforce
 * @date 2026
 */
public with sharing class GetVehiclesAction {
    
    public class GetVehiclesRequest {
        @InvocableVariable(label='Dealer ID' description='Id of the dealer Account' required=true)
        public String dealerId;
        
        @InvocableVariable(label='Model Filter' description='Optional filter for vehicle model')
        public String modelFilter;
    }
    
    public class GetVehiclesResponse {
        @InvocableVariable(label='Success' description='Whether the operation succeeded')
        public Boolean isSuccess;
        
        @InvocableVariable(label='Vehicle Models' description='Comma-separated list of available vehicle models')
        public String vehicleModels;
        
        @InvocableVariable(label='Vehicle Count' description='Number of available vehicles')
        public Integer vehicleCount;
        
        @InvocableVariable(label='Error Message' description='Error message if operation failed')
        public String errorMessage;
        
        @InvocableVariable(label='Error Type' description='Type of error that occurred')
        public String errorType;
    }
    
    @InvocableMethod(
        label='Get Available Vehicles'
        description='Retrieves available vehicles at specified dealer location'
        category='Test Drive Booking'
    )
    public static List<GetVehiclesResponse> execute(List<GetVehiclesRequest> requests) {
        List<GetVehiclesResponse> responses = new List<GetVehiclesResponse>();
        
        for (GetVehiclesRequest request : requests) {
            GetVehiclesResponse response = new GetVehiclesResponse();
            response.isSuccess = false;
            
            try {
                List<VehicleInventoryService.VehicleInfo> vehicles = 
                    VehicleInventoryService.getAvailableVehicles(
                        (Id)request.dealerId,
                        request.modelFilter
                    );
                
                Set<String> modelSet = new Set<String>();
                for (VehicleInventoryService.VehicleInfo v : vehicles) {
                    if (String.isNotBlank(v.model)) {
                        modelSet.add(v.model);
                    }
                }
                
                response.isSuccess = true;
                response.vehicleModels = String.join(new List<String>(modelSet), ', ');
                response.vehicleCount = vehicles.size();
                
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