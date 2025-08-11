pragma circom 2.0.0;

// S-box 组件 (x^5)
template Sbox() {
    signal input in;
    signal output out;
    signal t2, t4;
    t2 <== in * in;
    t4 <== t2 * t2;
    out <== t4 * in;
}

// 线性层 (MDS矩阵乘法)
template LinearLayer() {
    signal input in[3];
    signal output out[3];
    
    // M = [[2,1,1], [1,2,1], [1,1,2]]
    out[0] <== 2*in[0] + in[1] + in[2];
    out[1] <== in[0] + 2*in[1] + in[2];
    out[2] <== in[0] + in[1] + 2*in[2];
}

// 完整轮函数 (Full Round)
template FullRound(roundConstants) {
    signal input in[3];
    signal output out[3];
    
    // 加轮常数
    signal addRC[3];
    addRC[0] <== in[0] + roundConstants[0];
    addRC[1] <== in[1] + roundConstants[1];
    addRC[2] <== in[2] + roundConstants[2];
    
    // S-box层
    component sbox0 = Sbox();
    component sbox1 = Sbox();
    component sbox2 = Sbox();
    sbox0.in <== addRC[0];
    sbox1.in <== addRC[1];
    sbox2.in <== addRC[2];
    
    // 线性层
    component linear = LinearLayer();
    linear.in[0] <== sbox0.out;
    linear.in[1] <== sbox1.out;
    linear.in[2] <== sbox2.out;
    
    out[0] <== linear.out[0];
    out[1] <== linear.out[1];
    out[2] <== linear.out[2];
}

// 部分轮函数 (Partial Round)
template PartialRound(roundConstant) {
    signal input in[3];
    signal output out[3];
    
    // 只对第一个元素加常数和S-box
    signal addRC[3];
    addRC[0] <== in[0] + roundConstant;
    addRC[1] <== in[1];
    addRC[2] <== in[2];
    
    component sbox = Sbox();
    sbox.in <== addRC[0];
    
    // 线性层
    component linear = LinearLayer();
    linear.in[0] <== sbox.out;
    linear.in[1] <== addRC[1];
    linear.in[2] <== addRC[2];
    
    out[0] <== linear.out[0];
    out[1] <== linear.out[1];
    out[2] <== linear.out[2];
}

// Poseidon2 主电路
template Poseidon2() {
    signal input in[2];     // 私有输入 (2个域元素)
    signal output out;      // 哈希输出 (第一个状态元素)
    
    // 初始化状态 [0,0,0]
    signal state[3];
    state[0] <== 0;
    state[1] <== 0;
    state[2] <== 0;
    
    // 吸收输入 (只处理一个块)
    state[0] <== state[0] + in[0];
    state[1] <== state[1] + in[1];
    
    // 轮常数配置 (示例值，实际需用标准常数)
    var full_rounds = 8;
    var partial_rounds = 56;
    
    // 前4个完整轮 (R_F/2)
    for (var i = 0; i < 4; i++) {
        component round = FullRound([0,0,0]); // 实际应使用预计算常数
        round.in[0] <== state[0];
        round.in[1] <== state[1];
        round.in[2] <== state[2];
        state[0] <== round.out[0];
        state[1] <== round.out[1];
        state[2] <== round.out[2];
    }
    
    // 56个部分轮 (R_P)
    for (var i = 0; i < 56; i++) {
        component round = PartialRound(0); // 实际应使用预计算常数
        round.in[0] <== state[0];
        round.in[1] <== state[1];
        round.in[2] <== state[2];
        state[0] <== round.out[0];
        state[1] <== round.out[1];
        state[2] <== round.out[2];
    }
    
    // 后4个完整轮 (R_F/2)
    for (var i = 0; i < 4; i++) {
        component round = FullRound([0,0,0]); // 实际应使用预计算常数
        round.in[0] <== state[0];
        round.in[1] <== state[1];
        round.in[2] <== state[2];
        state[0] <== round.out[0];
        state[1] <== round.out[1];
        state[2] <== round.out[2];
    }
    
    // 输出哈希值 (第一个状态元素)
    out <== state[0];
}

// 验证电路
template Main() {
    signal input in_private[2];  // 私有输入
    signal input hash_output;     // 公开输入 (哈希值)
    
    component poseidon = Poseidon2();
    poseidon.in[0] <== in_private[0];
    poseidon.in[1] <== in_private[1];
    
    // 验证计算哈希值等于公开输入
    hash_output === poseidon.out;
}

component main = Main();