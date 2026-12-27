#ifndef HCL_BRIDGE_H
#define HCL_BRIDGE_H

char* parse_hcl_to_json(const char* input);
void free_hcl_string(char* ptr);

#endif