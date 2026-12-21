;
; The bits in the 65816 status register corresponding with condition codes
;
;                                           Z          C          V          N
;                                       nv----zc   nv----zc   nv----zc   nv----zc
__XC816_CONDBRANCH_PMASK:   .BYTE      %00000010, %00000001, %01000000, %10000000
