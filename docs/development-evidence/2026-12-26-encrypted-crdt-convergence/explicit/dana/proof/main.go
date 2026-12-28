// Isolated generated fixture. Setup, authors and readers run separately.
// A typed opening binds exactly one ASCII lowercase letter to a public
// context and fresh secret randomness. No signing or delivery policy here.
package main

import (
	"bufio"
	"bytes"
	"crypto/rand"
	"encoding/base64"
	"encoding/hex"
	"fmt"
	"io"
	"math/big"
	"os"
	"strings"

	"github.com/consensys/gnark-crypto/ecc"
	native "github.com/consensys/gnark-crypto/ecc/bls12-381/fr/mimc"
	"github.com/consensys/gnark/backend/groth16"
	"github.com/consensys/gnark/constraint"
	"github.com/consensys/gnark/frontend"
	"github.com/consensys/gnark/frontend/cs/r1cs"
	"github.com/consensys/gnark/logger"
	circuitHash "github.com/consensys/gnark/std/hash/mimc"
)

const curve = ecc.BLS12_381

type Letter struct {
	Context    frontend.Variable `gnark:",public"`
	Commitment frontend.Variable `gnark:",public"`
	Salt, Code frontend.Variable
}

func (l *Letter) Define(api frontend.API) error {
	// One allowed character. No comparisons on unconstrained encodings.
	valid := api.Sub(l.Code, 97)
	for i := 98; i <= 122; i++ {
		valid = api.Mul(valid, api.Sub(l.Code, i))
	}
	api.AssertIsEqual(valid, 0)
	h, err := circuitHash.NewMiMC(api)
	if err != nil {
		return err
	}
	h.Write(l.Context, l.Salt, l.Code)
	api.AssertIsEqual(l.Commitment, h.Sum())
	return nil
}

func must(err error) {
	if err != nil {
		panic(err)
	}
}
func compile() constraint.ConstraintSystem {
	c, err := frontend.Compile(curve.ScalarField(), r1cs.NewBuilder, &Letter{})
	must(err)
	return c
}
func dump(x io.WriterTo) []byte {
	var b bytes.Buffer
	_, err := x.WriteTo(&b)
	must(err)
	return b.Bytes()
}
func readKey(x io.ReaderFrom, path string) {
	b, err := os.ReadFile(path)
	must(err)
	r := bytes.NewReader(b)
	_, err = x.ReadFrom(r)
	must(err)
	if r.Len() != 0 {
		panic("trailing bytes")
	}
}
func value(s string) *big.Int {
	b, err := hex.DecodeString(s)
	must(err)
	n := new(big.Int).SetBytes(b)
	if len(b) != 32 || n.Cmp(curve.ScalarField()) >= 0 {
		panic("noncanonical scalar")
	}
	return n
}
func word(n *big.Int) string { return fmt.Sprintf("%064x", n) }
func commit(context, salt, code *big.Int) *big.Int {
	h := native.NewMiMC()
	for _, v := range []*big.Int{context, salt, code} {
		_, err := h.Write(v.FillBytes(make([]byte, 32)))
		must(err)
	}
	return new(big.Int).SetBytes(h.Sum(nil))
}

type session struct {
	c  constraint.ConstraintSystem
	pk groth16.ProvingKey
	vk groth16.VerifyingKey
}

func (s session) reply(fields []string) (answer string) {
	defer func() {
		if recover() != nil {
			answer = "refused"
		}
	}()
	ctx := value(fields[1])
	switch fields[0] {
	case "issue":
		if len(fields) != 3 || s.pk == nil || len(fields[2]) != 1 {
			return "refused"
		}
		code := big.NewInt(int64(fields[2][0]))
		salt, err := rand.Int(rand.Reader, curve.ScalarField())
		must(err)
		digest := commit(ctx, salt, code)
		w, err := frontend.NewWitness(&Letter{ctx, digest, salt, code}, curve.ScalarField())
		must(err)
		proof, err := groth16.Prove(s.c, s.pk, w)
		if err != nil {
			return "refused"
		}
		return strings.Join([]string{word(digest), base64.StdEncoding.EncodeToString(dump(proof)), word(salt)}, " ")
	case "verify":
		if len(fields) != 4 || s.vk == nil {
			return "refused"
		}
		d := value(fields[2])
		p, err := base64.StdEncoding.DecodeString(fields[3])
		must(err)
		proof := groth16.NewProof(curve)
		r := bytes.NewReader(p)
		_, err = proof.ReadFrom(r)
		must(err)
		if r.Len() != 0 || !bytes.Equal(p, dump(proof)) {
			return "refused"
		}
		w, err := frontend.NewWitness(&Letter{Context: ctx, Commitment: d}, curve.ScalarField(), frontend.PublicOnly())
		must(err)
		if groth16.Verify(proof, s.vk, w) == nil {
			return "valid"
		}
	case "open":
		if len(fields) != 5 || len(fields[4]) != 1 || s.vk == nil {
			return "refused"
		}
		b := fields[4][0]
		if b >= 'a' && b <= 'z' && value(fields[2]).Cmp(commit(ctx, value(fields[3]), big.NewInt(int64(b)))) == 0 {
			return "valid"
		}
	}
	return "refused"
}

func main() {
	logger.Disable()
	var s session
	switch os.Args[1] {
	case "setup":
		s.c = compile()
		pk, vk, err := groth16.Setup(s.c)
		must(err)
		must(os.WriteFile(os.Args[2], dump(pk), 0600))
		must(os.WriteFile(os.Args[3], dump(vk), 0600))
		fmt.Printf("constraints=%d pk=%d vk=%d\n", s.c.GetNbConstraints(), len(dump(pk)), len(dump(vk)))
		return
	case "author":
		s.c = compile()
		s.pk = groth16.NewProvingKey(curve)
		readKey(s.pk, os.Args[2])
	case "reader":
		s.vk = groth16.NewVerifyingKey(curve)
		readKey(s.vk, os.Args[2])
	default:
		panic("role")
	}
	in := bufio.NewScanner(os.Stdin)
	for in.Scan() {
		fmt.Println(s.reply(strings.Fields(in.Text())))
	}
	must(in.Err())
}
