public with sharing class WA_AgentService {

    // Put your agent ID in Custom Metadata/Label; keeping inline for clarity
    private static final String AGENT_ID = System.Label.Agentforce_AgentID;

    public class AIResponse {
        public String reply;
        public Map<String, Object> data;
        public Boolean complete;
    }

    public static AIResponse process(
        String userMsg,
        Map<String, Object> data,
        Boolean isExisting,
        String customerName,
        String address,
        String zip
    ) {
        if (data == null) data = new Map<String, Object>();

        try {
            // 1) Ensure agent session exists
            String sessionId = (data.containsKey('agentSessionId')) ? String.valueOf(data.get('agentSessionId')) : null;
            Integer seq = 1;
            if (data.containsKey('agentSequenceId')) {
                try { seq = Integer.valueOf(String.valueOf(data.get('agentSequenceId'))); } catch (Exception ignore) {system.debug('@@@ : ');}
            }

            if (String.isBlank(sessionId)) {
                
                System.debug('@@@ Starting Agent Session');
                sessionId = startAgentSession();
                System.debug('@@@ Agent Session Started: ' + sessionId);

                data.put('agentSessionId', sessionId);
                data.put('agentSequenceId', 1);
                seq = 1;
            }

            // 2) Send message to agent (sync endpoint)
            
            System.debug('@@@ Sending Sync Message');
            String replyText = sendSyncMessage(sessionId, seq, userMsg);
            System.debug('@@@ Sync Message Sent: ' + replyText);


            // 3) Increment sequence id for next turn
            data.put('agentSequenceId', seq + 1);

            AIResponse out = new AIResponse();
            out.reply = replyText;
            out.data = data;

            // Keep complete=false unless you want to end session on keyword
            out.complete = false;
            return out;

        } catch (Exception e) {
            System.debug('@@ Agent API ERROR: ' + e.getMessage());

            // fallback to rules-based WA_AIService (optional)
            WA_AIService.AIResponse fb = WA_AIService.process(userMsg, data, isExisting, customerName);
            AIResponse out = new AIResponse();
            out.reply = (fb != null) ? fb.reply : 'Sorry, something went wrong. Please try again.';
            out.data = (fb != null && fb.data != null) ? fb.data : data;
            out.complete = (fb != null && fb.complete != null) ? fb.complete : false;
            return out;
        }
    }

    // --- Agent API calls ---

    private static String startAgentSession() {
        HttpRequest req = new HttpRequest();
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');

        // Agent API Start Session endpoint (docs)
        // POST https://api.salesforce.com/einstein/ai-agent/v1/agents/{AGENT_ID}/sessions  [2](https://developer.salesforce.com/docs/ai/agentforce/guide/agent-api-examples.html)
        req.setEndpoint('callout:Agentforce_API/einstein/ai-agent/v1/agents/' + AGENT_ID + '/sessions');
        req.setTimeout(60000);

        String myDomain = URL.getOrgDomainUrl().toExternalForm();

        Map<String, Object> body = new Map<String, Object>{
            'externalSessionKey' => String.valueOf(Crypto.getRandomLong()) + '-' + String.valueOf(DateTime.now().getTime()),
            'instanceConfig' => new Map<String, Object>{ 'endpoint' => myDomain },
            'streamingCapabilities' => new Map<String, Object>{ 'chunkTypes' => new List<Object>{ 'Text' } },
            'bypassUser' => true
        };

        req.setBody(JSON.serialize(body));

        HttpResponse res = new Http().send(req);
        if (res.getStatusCode() < 200 || res.getStatusCode() >= 300) {
            throw new CalloutException('StartSession failed: ' + res.getStatus() + ' ' + res.getBody());
        }

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
        return String.valueOf(parsed.get('sessionId'));
    }

    private static String sendSyncMessage(String sessionId, Integer sequenceId, String text) {
        HttpRequest req = new HttpRequest();
        req.setMethod('POST');
        req.setHeader('Accept', 'application/json');
        req.setHeader('Content-Type', 'application/json');

        // Agent API Send Sync Message endpoint (docs)
        // POST https://api.salesforce.com/einstein/ai-agent/v1/sessions/{SESSION_ID}/messages [2](https://developer.salesforce.com/docs/ai/agentforce/guide/agent-api-examples.html)
        req.setEndpoint('callout:Agentforce_API/einstein/ai-agent/v1/sessions/' + sessionId + '/messages');
        req.setTimeout(60000);

        Map<String, Object> body = new Map<String, Object>{
            'message' => new Map<String, Object>{
                'sequenceId' => sequenceId,
                'type' => 'Text',
                'text' => text
            }
        };

        req.setBody(JSON.serialize(body));

        HttpResponse res = new Http().send(req);
        if (res.getStatusCode() < 200 || res.getStatusCode() >= 300) {
            throw new CalloutException('SendMessage failed: ' + res.getStatus() + ' ' + res.getBody());
        }

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());

        // Response contains messages[] with type Inform and message text (docs shows "Inform.message"). [2](https://developer.salesforce.com/docs/ai/agentforce/guide/agent-api-examples.html)
        List<Object> msgs = (List<Object>) parsed.get('messages');
        if (msgs != null && !msgs.isEmpty()) {
            // pick last message
            Map<String, Object> last = (Map<String, Object>) msgs[msgs.size() - 1];
            if (last != null && last.containsKey('message')) {
                return String.valueOf(last.get('message'));
            }
        }
        return 'Sorry, I did not understand that.';
    }
}
/*public with sharing class WA_AgentService {

    public class AIResponse {
        public String reply;
        public Map<String, Object> data;
        public Boolean complete;
    }

    public static AIResponse process(
        String userMsg,
        Map<String, Object> data,
        Boolean isExisting,
        String customerName,
        String address,
        String zip
    ){

        try {
            // 🔹 Inject existing customer data (read-only)
            if(isExisting) {
                if(!data.containsKey('address') && address != null) {
                    data.put('address', address);
                }
                if(!data.containsKey('zip') && zip != null) {
                    data.put('zip', zip);
                }
            }
            String prompt = buildPrompt(userMsg, data, isExisting, customerName);

            Http http = new Http();
            HttpRequest req = new HttpRequest();

            req.setEndpoint('callout:Einstein_GPT_API');
            req.setMethod('POST');
            req.setHeader('Content-Type', 'application/json');

            req.setBody(JSON.serialize(new Map<String, Object>{
                'prompt' => prompt,
                'temperature' => 0.2
            }));

            HttpResponse res = http.send(req);

            if(res.getStatusCode() != 200) {
                throw new CalloutException(res.getBody());
            }

            Map<String, Object> result =
                (Map<String, Object>) JSON.deserializeUntyped(res.getBody());

            String raw = String.valueOf(result.get('text'));

            return parseResponse(raw);

        } catch(Exception e) {
            System.debug('@@ AI ERROR: ' + e.getMessage());

            // 🔁 FALLBACK
            WA_AIService.AIResponse fallback = WA_AIService.process(userMsg, data, isExisting, customerName);
            
            if(fallback == null) {
                AIResponse res = new AIResponse();
                res.reply = 'Sorry, something went wrong. Please try again.';
                res.data = data;
                res.complete = false;
                return res;
            }
        
            AIResponse res = new AIResponse();
            res.reply = fallback.reply;
            res.data = fallback.data;
            res.complete = fallback.complete;
            
            return res;
        }
    }

    private static String buildPrompt(
        String userMsg,
        Map<String, Object> data,
        Boolean isExisting,
        String name
    ) {

        String jsonData = JSON.serialize(data);

        return 'You are an AI assistant for Electra Cars...\n\n' +
               'Existing customer: ' + isExisting + '\n' +
               'Customer name: ' + name + '\n\n' +
               'Already collected data:\n' + jsonData + '\n\n' +
               'User message:\n' + userMsg;
    }

    private static AIResponse parseResponse(String raw) {

        raw = raw.replace('```json', '').replace('```', '').trim();

        Map<String, Object> parsed =
            (Map<String, Object>) JSON.deserializeUntyped(raw);

        AIResponse res = new AIResponse();
        res.reply = (String) parsed.get('reply');
        res.data = (Map<String, Object>) parsed.get('data');
        res.complete = (Boolean) parsed.get('complete');

        return res;
    }
}*/